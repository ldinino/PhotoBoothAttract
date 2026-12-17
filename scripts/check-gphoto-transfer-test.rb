#!/usr/bin/env ruby
require 'fileutils'
require 'json'
require 'open3'
require 'pathname'
require 'tmpdir'

driver = Pathname.new(__dir__).join('gphoto-transfer-test.rb').realpath
fixture = <<'FAKE'
#!/usr/bin/ruby
require 'base64'
require 'fileutils'
STDOUT.sync = true
if ARGV.include?('--version')
  puts "gphoto2 2.5.32\nlibgphoto2 2.5.34"
  exit 0
end
if ARGV.include?('--auto-detect')
  exit 0 if ENV['FAKE_CASE'] == 'missing'
  puts 'Sony Alpha-A6600 (PC Control)  usb:008,004'
  exit 0
end
memory = ENV['FAKE_CASE'] == 'queued' ? '32769' : '0'
['card+sdram', 'Extra Fine', memory].each do |value|
  puts "Label: Test\nCurrent: #{value}\nEND"
end
exit 0 unless ARGV.any? { |argument| argument.start_with?('--wait-event-and-download=') }
puts 'Waiting for 1 frames from the camera. Press Ctrl-C to abort.'
if %w[queued timeout stopped].include?(ENV['FAKE_CASE'])
  Signal.trap('USR2') { exit 0 }
  Signal.trap('TERM') { exit 0 }
  loop { IO.select(nil, nil, nil, 0.1) }
end
filename = ARGV[ARGV.index('--filename') + 1].sub('%03n', '001').sub('%C', 'png')
FileUtils.mkdir_p(File.dirname(filename))
File.binwrite(filename, Base64.decode64('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aWQAAAABJRU5ErkJggg=='))
puts 'UNKNOWN SERIAL_PRIVATE_SHOULD_NOT_BE_LOGGED'
puts 'Downloading a private camera filename'
puts "Saving file as #{filename}"
exit 0
FAKE

Dir.mktmpdir('pba-gphoto-driver-tests-') do |temporary|
  root = Pathname.new(temporary)
  fake = root.join('gphoto2')
  fake.write(fixture)
  FileUtils.chmod(0o755, fake)
  cases = [
    ['missing', [], '', 1, 'FAILED_TO_START_OR_RUN'],
    ['cancelled', [], "NO\n", 3, 'CANCELLED_BEFORE_SESSION'],
    ['preflight', ['--preflight'], '', 0, 'PREFLIGHT_ONLY'],
    ['success', [], "ARM\n", 0, 'PASS_TRANSFER_FILE_CHECKS'],
    ['queued', [], "ARM\n", 1, 'Queued RAM image present; do not confuse it with a fresh test photo'],
    ['stopped', ['--timeout', '15'], '', 1, 'OPERATOR_STOPPED'],
    ['timeout', ['--timeout', '15'], "ARM\n", 1, 'NO_SHUTTER_MARK_RECORDED']
  ]
  cases.each do |name, arguments, input, expected_code, outcome|
    output_root = root.join(name)
    environment = {'PATH' => "#{root}:#{ENV['PATH']}", 'FAKE_CASE' => name}
    if name == 'stopped'
      stdout = ''
      stderr = ''
      result = nil
      Open3.popen3(environment, '/usr/bin/ruby', driver.to_s, '--output', output_root.to_s, *arguments) do |stdin, output, errors, waiter|
        error_reader = Thread.new { errors.read }
        stdin.write("ARM\n")
        stdin.flush
        output.each_line do |line|
          stdout << line
          if line.match?(/\sARMED\s+\{/)
            stdin.write("\n")
            stdin.flush
          elsif line.include?('OPERATOR_SHUTTER_MARK')
            stdin.write("q\n")
            stdin.flush
            stdin.close
          end
        end
        stderr = error_reader.value
        result = waiter.value
      end
    else
      stdout, stderr, result = Open3.capture3(environment, '/usr/bin/ruby', driver.to_s,
          '--output', output_root.to_s, *arguments, stdin_data: input)
    end
    abort "FAIL #{name}: exit #{result.exitstatus}\n#{stdout}\n#{stderr}" unless result.exitstatus == expected_code
    reports = output_root.glob('*/report.jsonl')
    abort "FAIL #{name}: report missing" unless reports.length == 1
    text = reports.first.read
    entries = text.each_line.map { |line| JSON.parse(line) }
    final = entries.reverse.find { |entry| entry['event'] == 'RESULT' }
    abort "FAIL #{name}: incorrect outcome #{final.inspect}" unless final && final['outcome'] == outcome
    abort "FAIL #{name}: leaked private payload" if text.include?('SERIAL_PRIVATE') || text.include?('private camera filename')
    if name == 'missing'
      detection = entries.find { |entry| entry['event'] == 'DETECTION' }
      abort 'FAIL missing-camera count not recorded' unless detection && detection['eligible_camera_count'] == 0
    end
    if name == 'success'
      events = entries.map { |entry| entry.fetch('event') }
      %w[CONFIG ARMED FILE_SAVED IMAGE_CHECK COMMAND_EXIT AFTERCHECK_CONFIG].each do |event|
        abort "FAIL success: #{event} missing" unless events.include?(event)
      end
      abort 'FAIL readiness order' unless events.index('CONFIG') < events.index('ARMED') && events.index('ARMED') < events.index('FILE_SAVED')
    end
    if name == 'stopped'
      events = entries.map { |entry| entry.fetch('event') }
      abort 'FAIL operator marker missing' unless events.include?('OPERATOR_SHUTTER_MARK')
      abort 'FAIL operator stop opened an aftercheck session' unless events.include?('AFTERCHECK_SKIPPED') && !events.include?('AFTERCHECK_CONFIG')
    end
    puts "PASS #{name}: #{outcome}"
  end
end
puts 'ALL PASSED: simulated CLI only; no camera access'