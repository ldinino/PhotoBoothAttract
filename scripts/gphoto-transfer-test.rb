#!/usr/bin/env ruby
require 'json'
require 'digest'
require 'fileutils'
require 'open3'
require 'optparse'
require 'pathname'
require 'pty'
require 'time'
require 'timeout'
require 'tmpdir'

module TransferTest
  CONFIG_KEYS = %w[/main/settings/capturetarget /main/capturesettings/imagequality /main/other/d215].freeze

  def self.camera_entries(text)
    text.each_line.map do |line|
      match = line.match(/\A(.+?)\s+(usb:\d+,\d+)\s*\z/)
      next unless match
      model = match[1].strip
      next unless ['Sony Alpha-A6600 (PC Control)', 'Sony:Alpha-A6600 (PC Control)', 'Sony DSC-RX100M7 (PC Control)', 'Sony:DSC-RX100M7 (PC Control)'].include?(model)
      { 'model' => model, 'port' => match[2] }
    end.compact
  end

  def self.config_blocks(text)
    blocks = text.split(/^END\s*$/).reject { |block| block.strip.empty? }
    raise 'Incomplete configuration response' unless blocks.length == CONFIG_KEYS.length
    CONFIG_KEYS.zip(blocks).each_with_object({}) do |(key, block), values|
      current = block[/^Current:\s*([^\r\n]+)$/, 1]
      raise "Missing current value for #{key}" unless current
      values[key] = current.strip
    end
  end

  def self.pending_empty?(value)
    %w[0 32768 0x8000].include?(value.to_s.downcase)
  end

  def self.timeout_result(markers, downloads)
    return 'PARTIAL_TRANSFER' if downloads > 0
    markers > 0 ? 'NO_IMAGE_AFTER_OPERATOR_MARK' : 'NO_SHUTTER_MARK_RECORDED'
  end

  def self.busy?
    _, _, result = Open3.capture3('pgrep', '-f', '(^|/)(Remote|Imaging Edge Desktop|PhotoBooth Assistant|PhotoBooth Attract|PhotoBoothAttract|SDKProbe|gphoto2)( |$)')
    raise 'Cannot check tethering processes' unless [0, 1].include?(result.exitstatus)
    result.exitstatus == 0
  end

  def self.read_command(arguments, home, seconds = 30)
    Open3.popen3({'HOME' => home, 'LC_ALL' => 'C'}, *arguments, chdir: home) do |input, output, errors, waiter|
      input.close
      stdout = Thread.new { output.read }
      stderr = Thread.new { errors.read }
      begin
        Timeout.timeout(seconds) { waiter.value }
      rescue Timeout::Error
        Process.kill('TERM', waiter.pid) rescue Errno::ESRCH
        begin
          Timeout.timeout(3) { waiter.value }
        rescue Timeout::Error
          Process.kill('KILL', waiter.pid) rescue Errno::ESRCH
          waiter.value
        end
        raise 'Read-only command exceeded its deadline'
      end
      text = stdout.value
      diagnostic_bytes = stderr.value.bytesize
      raise "Command failed (exit #{waiter.value.exitstatus}; #{diagnostic_bytes} diagnostic bytes suppressed)" unless waiter.value.success?
      text
    end
  end

  class Report
    attr_reader :root

    def initialize(root)
      @root = root
      @started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      @json = File.open(File.join(root, 'report.jsonl'), 'w')
      @text = File.open(File.join(root, 'report.txt'), 'w')
    end

    def event(type, fields = {})
      elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - @started
      entry = {'time_utc' => Time.now.utc.iso8601(3), 'elapsed_s' => elapsed.round(3), 'event' => type}.merge(fields)
      @json.puts(JSON.generate(entry))
      @json.flush
      line = format('%7.3fs %-22s %s', elapsed, type, JSON.generate(fields))
      @text.puts(line)
      @text.flush
      puts line
      STDOUT.flush
    end

    def close
      @json.close
      @text.close
    end
  end

  def self.image_details(path)
    bytes = File.size(path)
    raise 'Empty downloaded file' if bytes == 0
    output, _, result = Open3.capture3('/usr/bin/sips', '-g', 'format', '-g', 'pixelWidth', '-g', 'pixelHeight', path)
    raise 'Image metadata could not be read' unless result.success?
    width = output[/pixelWidth:\s*(\d+)/, 1].to_i
    height = output[/pixelHeight:\s*(\d+)/, 1].to_i
    raise 'Invalid downloaded image dimensions' unless width > 0 && height > 0
    format = output[/format:\s*(\S+)/, 1]
    if format == 'jpeg'
      File.open(path, 'rb') do |file|
        raise 'Incomplete JPEG signature' unless file.read(2) == "\xFF\xD8".b
        file.seek(-2, IO::SEEK_END)
        raise 'JPEG end marker missing' unless file.read(2) == "\xFF\xD9".b
      end
    end
    {'local_file' => File.basename(path), 'bytes' => bytes, 'format' => format,
     'width' => width, 'height' => height, 'sha256' => Digest::SHA256.file(path).hexdigest}
  end

  def self.listen(camera, options, report, home)
    destination = File.join(report.root, 'photos')
    FileUtils.mkdir_p(destination)
    arguments = ['gphoto2', '--camera', camera.fetch('model'), '--port', camera.fetch('port'),
                 '--keep', '--filename', File.join(destination, 'image-%03n.%C')]
    CONFIG_KEYS.each { |key| arguments.concat(['--get-config', key]) }
    arguments << "--wait-event-and-download=#{options.fetch(:frames)}f"
    report.event('CONNECTING', {'requested_files' => options.fetch(:frames), 'timeout_s' => options.fetch(:timeout), 'keep_camera_files' => true})
    marks = 0
    downloads = 0
    armed = false
    config_text = ''
    end_count = 0
    pending = ''
    started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    stop_at = nil
    failure = nil
    command_status = nil
    input_active = true
    cancelled = false
    result_code = 1
    child_pid = nil
    previous_signal = Signal.trap('INT') { cancelled = true }

    PTY.spawn({'HOME' => home, 'LC_ALL' => 'C'}, *arguments, chdir: report.root) do |reader, writer, pid|
      child_pid = pid
      writer.close
      reader_active = true
      loop do
        now = Process.clock_gettime(Process::CLOCK_MONOTONIC)
        if !stop_at && (cancelled || failure || now - started >= (armed ? options.fetch(:timeout) : 35))
          failure ||= cancelled ? 'OPERATOR_STOPPED' : (armed ? timeout_result(marks, downloads) : 'CONNECT_OR_PREFLIGHT_TIMEOUT')
          report.event('STOP_REQUESTED', {'reason' => failure})
          Process.kill('USR2', pid) rescue Errno::ESRCH
          stop_at = now
        end
        if stop_at && now - stop_at >= 5
          Process.kill(now - stop_at >= 8 ? 'KILL' : 'TERM', pid) rescue Errno::ESRCH
        end
        channels = []
        channels << reader if reader_active
        channels << STDIN if input_active
        ready = IO.select(channels, nil, nil, 0.1)&.first || []
        if ready.include?(STDIN)
          line = STDIN.gets
          if line.nil?
            input_active = false
          elsif line.strip.downcase == 'q'
            cancelled = true
          elsif armed
            marks += 1
            report.event('OPERATOR_SHUTTER_MARK', {'number' => marks, 'note' => 'operator marker, not camera proof'})
          else
            report.event('OPERATOR_INPUT', {'note' => 'not armed yet; no shutter marker recorded'})
          end
        end
        if ready.include?(reader)
          begin
            pending << reader.read_nonblock(4096)
            while (newline = pending.index(/[\r\n]/))
              line = pending.slice!(0..newline).strip
              next if line.empty?
              unless armed
                config_text << line << "\n"
                end_count += 1 if line == 'END'
              end
              if line.start_with?('Waiting for ')
                begin
                  raise 'Connection preflight did not finish' unless end_count == CONFIG_KEYS.length
                  values = config_blocks(config_text.sub(/^Waiting for .*$/m, ''))
                  report.event('CONFIG', values)
                  raise 'Queued RAM image present; do not confuse it with a fresh test photo' unless pending_empty?(values.fetch(CONFIG_KEYS.last))
                  armed = true
                  started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
                  report.event('ARMED', {'instruction' => 'take a synthetic photo with the physical shutter; Enter marks your press; q stops'})
                rescue StandardError => error
                  failure = error.message
                end
              elsif line.start_with?('Saving file as ')
                downloads += 1
                report.event('FILE_SAVED', {'number' => downloads})
              elsif line.start_with?('Downloading ')
                report.event('DOWNLOAD_STARTED')
              elsif line.start_with?('CAPTURECOMPLETE')
                report.event('CAMERA_CAPTURE_COMPLETE')
              elsif line.start_with?('FILEADDED', 'FILECHANGED', 'FOLDERADDED')
                report.event('CAMERA_EVENT', {'type' => line.split.first})
              elsif line.start_with?('Deleting ')
                failure = 'Unexpected deletion message'
              elsif line.start_with?('*** Error')
                report.event('CAMERA_ERROR', {'code' => line[/Error \((-?\d+)/, 1], 'detail' => 'raw camera diagnostic suppressed'})
              elsif line.start_with?('UNKNOWN')
                report.event('CAMERA_EVENT', {'type' => 'UNKNOWN', 'detail' => 'property payload suppressed'})
              end
            end
            if pending.bytesize > 16_384
              pending.clear
              report.event('DIAGNOSTIC_SUPPRESSED', {'reason' => 'oversize unterminated output'})
            end
          rescue EOFError, Errno::EIO
            reader_active = false
          rescue IO::WaitReadable
          end
        end
        begin
          ended = command_status ? nil : Process.waitpid2(pid, Process::WNOHANG)
          if ended
            command_status = ended[1]
            break unless reader_active
          end
        rescue Errno::ECHILD
          raise 'Child status was lost' unless command_status
        end
        break if command_status && !reader_active
      end
      report.event('COMMAND_EXIT', {'code' => command_status&.exitstatus, 'signal' => command_status&.termsig,
                                    'shutter_marks' => marks, 'download_messages' => downloads})
      files = Dir.children(destination).map { |name| File.join(destination, name) }.select { |path| File.file?(path) }
      valid = 0
      files.each do |path|
        begin
          report.event('IMAGE_CHECK', image_details(path))
          valid += 1
        rescue StandardError => error
          report.event('IMAGE_CHECK_FAILED', {'local_file' => File.basename(path), 'reason' => error.message})
        end
      end
      if cancelled || busy?
        report.event('AFTERCHECK_SKIPPED', {'reason' => cancelled ? 'operator stopped; no new session' : 'tether/event process active'})
      else
        begin
          arguments = ['gphoto2', '--camera', camera.fetch('model'), '--port', camera.fetch('port')]
          CONFIG_KEYS.each { |key| arguments.concat(['--get-config', key]) }
          report.event('AFTERCHECK_CONFIG', config_blocks(read_command(arguments, home)))
        rescue StandardError => error
          report.event('AFTERCHECK_FAILED', {'reason' => error.message})
        end
      end
      success = failure.nil? && armed && command_status&.success? && valid == options.fetch(:frames)
      report.event('RESULT', {'outcome' => success ? 'PASS_TRANSFER_FILE_CHECKS' : (failure || 'INCOMPLETE_OR_FAILED_TRANSFER'),
                              'valid_files' => valid, 'full_pixel_decode' => 'not tested by this script',
                              'sd_card_bypass' => 'not established'})
      result_code = success ? 0 : 1
    end
    result_code
  ensure
    if child_pid && command_status.nil?
      begin
        unless Process.waitpid2(child_pid, Process::WNOHANG)
          Process.kill('TERM', child_pid)
          begin
            Timeout.timeout(3) { Process.waitpid(child_pid) }
          rescue Timeout::Error
            Process.kill('KILL', child_pid)
            Process.waitpid(child_pid)
          end
        end
      rescue Errno::ECHILD, Errno::ESRCH
      end
    end
    Signal.trap('INT', previous_signal) if previous_signal
  end

  def self.run(options)
    raise 'Close Imaging Edge and PhotoBooth Assistant before the test' if busy?
    FileUtils.mkdir_p(options.fetch(:output))
    root = Dir.mktmpdir('transfer-', options.fetch(:output))
    report = Report.new(root)
    begin
      Dir.mktmpdir('pba-gphoto-test-home-') do |home|
        hardware, _, _ = Open3.capture3('sysctl', '-n', 'hw.model')
        os, _, _ = Open3.capture3('sw_vers', '-productVersion')
        build, _, _ = Open3.capture3('sw_vers', '-buildVersion')
        architecture, _, _ = Open3.capture3('uname', '-m')
        versions = read_command(['gphoto2', '--version'], home).lines.map(&:strip).select { |line| line.match?(/\A(?:gphoto2|libgphoto2|libgphoto2_port)\s+\d/) }
        report.event('ENVIRONMENT', {'hardware' => hardware.strip, 'os' => os.strip, 'os_build' => build.strip,
                  'architecture' => architecture.strip, 'tool_versions' => versions,
                                    'script_sha256' => Digest::SHA256.file(__FILE__).hexdigest})
        cameras = camera_entries(read_command(['gphoto2', '--auto-detect'], home))
        report.event('DETECTION', {'eligible_camera_count' => cameras.length})
        raise 'Connect exactly one A6600 or RX100 VII in PC Remote mode' unless cameras.length == 1
        camera = cameras.first
        report.event('DETECTED', camera)
        if options.fetch(:preflight)
          arguments = ['gphoto2', '--camera', camera.fetch('model'), '--port', camera.fetch('port')]
          CONFIG_KEYS.each { |key| arguments.concat(['--get-config', key]) }
          values = config_blocks(read_command(arguments, home))
          report.event('CONFIG', values)
          report.event('RESULT', {'outcome' => 'PREFLIGHT_ONLY', 'pending_ram_empty' => pending_empty?(values.fetch(CONFIG_KEYS.last)), 'no_download_requested' => true})
          return 0
        end
        puts 'Only synthetic test scenes. Camera controls focus/color/exposure; storage settings stay unchanged.'
        puts 'Sony initialization may request application-control priority. No remote shutter or card deletion commands.'
        puts 'Type ARM when at the camera. Wait for ARMED before pressing its shutter. Enter records your own shutter marker; q stops.'
        STDOUT.flush
        unless STDIN.gets&.strip == 'ARM'
          report.event('RESULT', {'outcome' => 'CANCELLED_BEFORE_SESSION'})
          return 3
        end
        raise 'A tether/event process started; no transfer session opened' if busy?
        listen(camera, options, report, home)
      end
    rescue StandardError => error
      report.event('RESULT', {'outcome' => 'FAILED_TO_START_OR_RUN', 'reason' => error.message})
      1
    ensure
      report.close
      puts "Reports and local test photos: #{root}"
      puts 'Share report.txt and report.jsonl only. Do not upload the photos or private camera exports.'
    end
  end

  def self.self_test
    entries = camera_entries("Model Port\nSony Alpha-A6600 (PC Control)  usb:008,004\nUnrelated device  usb:001,002\n")
    raise 'Device parser selects unrelated devices' unless entries == [{ 'model' => 'Sony Alpha-A6600 (PC Control)', 'port' => 'usb:008,004' }]
    values = config_blocks("Label: Capture Target\nCurrent: card+sdram\nEND\nLabel: Image Quality\nCurrent: Extra Fine\nEND\nLabel: Objects in memory\nCurrent: 0\nEND\n")
    raise 'Config parser lost values' unless values[CONFIG_KEYS[0]] == 'card+sdram' && values[CONFIG_KEYS[2]] == '0'
    raise 'Queued-photo guard broken' unless pending_empty?('0') && pending_empty?('0x8000') && !pending_empty?('32769')
    raise 'Timeout classification broken' unless timeout_result(0, 0) == 'NO_SHUTTER_MARK_RECORDED' && timeout_result(1, 0) == 'NO_IMAGE_AFTER_OPERATOR_MARK' && timeout_result(1, 1) == 'PARTIAL_TRANSFER'
    puts 'PASS offline device/config parsing, queued-image guard and timeout classification'
    puts 'No camera access performed'
  end
end

if $PROGRAM_NAME == __FILE__
  if ARGV == ['--self-test']
    TransferTest.self_test
  else
    source_tree = File.directory?(File.expand_path('../PhotoBoothAttract.xcodeproj', __dir__))
    default_output = source_tree ? File.expand_path('../dist/GPhotoTransferTests', __dir__) : File.join(__dir__, 'results')
    options = {output: default_output, frames: 1, timeout: 120, preflight: false}
    parser = OptionParser.new do |arguments|
      arguments.on('--output DIRECTORY') { |value| options[:output] = File.expand_path(value) }
      arguments.on('--frames INTEGER', Integer) { |value| options[:frames] = value }
      arguments.on('--timeout INTEGER', Integer) { |value| options[:timeout] = value }
      arguments.on('--preflight') { options[:preflight] = true }
    end
    begin
      parser.parse!
      raise 'Frames must be 1-10; timeout must be 15-600 seconds; no positional arguments' unless ARGV.empty? && (1..10).cover?(options[:frames]) && (15..600).cover?(options[:timeout])
      exit TransferTest.run(options)
    rescue StandardError => error
      warn error.message
      exit 3
    end
  end
end