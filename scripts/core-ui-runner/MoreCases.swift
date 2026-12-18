import AppKit
import CryptoKit
import ImageIO
import ApplicationServices
import Darwin

// MARK: - Native: attachments, orientation, responsiveness, displays

let cornerOrder = ["TL", "TR", "BL", "BR"]
/// Where raw corners TL, TR, BL, BR land for EXIF orientation 1...8.
let orientationMap: [Int: [String]] = [
    1: ["TL", "TR", "BL", "BR"], 2: ["TR", "TL", "BR", "BL"], 3: ["BR", "BL", "TR", "TL"], 4: ["BL", "BR", "TL", "TR"],
    5: ["TL", "BL", "TR", "BR"], 6: ["TR", "BR", "TL", "BL"], 7: ["BR", "TR", "BL", "TL"], 8: ["BL", "TL", "BR", "TR"],
]
let markerColors: [RGB] = [(255, 255, 255), (0, 0, 0), (255, 0, 0), gray]
let markerNames = ["white", "black", "red", "gray"]

func cornerClasses(_ image: CGImage) -> [String: String] {
    let p = Pixels(image)
    let inset = Int(Double(min(p.w, p.h)) * 0.05)
    let spots = ["TL": (inset, inset), "TR": (p.w - inset - 1, inset), "BL": (inset, p.h - inset - 1), "BR": (p.w - inset - 1, p.h - inset - 1)]
    return spots.mapValues { spot in
        let c = p.at(spot.0, spot.1)
        return markerNames[(0..<4).min { distance(markerColors[$0], c) < distance(markerColors[$1], c) }!]
    }
}

func expectedCorners(orientation: Int) -> [String: String] {
    var result: [String: String] = [:]
    for (raw, display) in orientationMap[orientation]!.enumerated() { result[display] = markerNames[raw] }
    return result
}

/// Centering must hold for nonzero/negative origins, oversize windows and portrait screens.
func expectCenteringGeometry() {
    let visible = NSRect(x: -1440, y: 200, width: 1440, height: 800)
    let centered = AppDelegate.centeredFrame(size: NSSize(width: 1024, height: 768), in: visible)
    expect(centered == NSRect(x: -1232, y: 216, width: 1024, height: 768), "negative-origin centering: \(centered)")
    let shrunk = AppDelegate.centeredFrame(size: NSSize(width: 2000, height: 2000), in: visible)
    expect(shrunk == visible, "oversize window not fitted: \(shrunk)")
    let portrait = NSRect(x: 100, y: -300, width: 900, height: 1600)
    expect(portrait.contains(AppDelegate.centeredFrame(size: NSSize(width: 1024, height: 768), in: portrait)), "portrait result escapes the screen")
}

func moreCases() {
    runCase("N08", "NATIVE", "Attachment isolation and orientation (EXIF 1-8 JPEG, portrait/landscape JPEG+PNG); no Messages draft") {
        let folder = makeFolder("attach")
        var created: [URL] = []
        defer { created.forEach { try? FileManager.default.removeItem(at: $0.deletingLastPathComponent()) } }

        let first = writeNumbered(1, in: folder, name: "same-name.jpg")
        let firstBytes = try! Data(contentsOf: first), firstHash = sha(first)
        let second = writeNumbered(2, in: makeFolder("attach2"), name: "same-name.jpg")
        let a = MessageManager.shared.attachmentURL(for: firstBytes, name: "same-name.jpg", stripGPS: true)
        let b = MessageManager.shared.attachmentURL(for: try! Data(contentsOf: second), name: "same-name.jpg", stripGPS: true)
        created += [a, b].compactMap { $0 }
        expect(a != nil && b != nil && a!.deletingLastPathComponent() != b!.deletingLastPathComponent(), "same-named requests share a directory")
        expect(a.flatMap { try? Data(contentsOf: $0) } != b.flatMap { try? Data(contentsOf: $0) }, "same-named requests share bytes")
        expect(sha(first) == firstHash, "original changed by attachment preparation")

        for (name, png, portrait) in [("landscape.jpg", false, false), ("portrait.jpg", false, true), ("landscape.png", true, false), ("portrait.png", true, true)] {
            let url = writeNumbered(3, in: folder, name: name, png: png, portrait: portrait)
            guard let out = MessageManager.shared.attachmentURL(for: try! Data(contentsOf: url), name: name, stripGPS: true) else { failures.append("\(name): no attachment"); continue }
            created.append(out)
            let size = CGImageSourceCreateWithURL(out as CFURL, nil).flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) }.map { ($0.width, $0.height) }
            expect(size.map { portrait ? $0.1 > $0.0 : $0.0 > $0.1 } == true, "\(name): attachment aspect \(String(describing: size))")
        }

        for orientation in 1...8 {
            let ctx = makeContext(600, 400)
            draw(ctx, width: 600, height: 400, background: gray, label: nil)
            let url = folder.appendingPathComponent("exif-\(orientation).jpg")
            writeImage(ctx.makeImage()!, to: url, type: .jpeg, orientation: orientation, quality: 0.95)
            let want = expectedCorners(orientation: orientation)

            if let out = MessageManager.shared.attachmentURL(for: try! Data(contentsOf: url), name: url.lastPathComponent, stripGPS: true),
               let image = CGImageSourceCreateWithURL(out as CFURL, nil).flatMap({ CGImageSourceCreateImageAtIndex($0, 0, nil) }) {
                created.append(out)
                expect(cornerClasses(image) == want, "EXIF \(orientation) attachment corners \(cornerClasses(image)), want \(want)")
                expect((orientation >= 5) == (image.height > image.width), "EXIF \(orientation) attachment orientation not applied to dimensions")
            } else { failures.append("EXIF \(orientation): no attachment") }

            if let thumbnail = PhotoModel(url: url)?.thumbnail.cgImage(forProposedRect: nil, context: nil, hints: nil) {
                expect(cornerClasses(thumbnail) == want, "EXIF \(orientation) guest/assistant thumbnail corners \(cornerClasses(thumbnail)), want \(want)")
            } else { failures.append("EXIF \(orientation): no thumbnail") }
            if case .success(let preview) = PhotoModel(url: url)?.previewCGImage() {
                expect(cornerClasses(preview) == want, "EXIF \(orientation) full-screen preview has wrong orientation")
            } else { failures.append("EXIF \(orientation): no full-screen preview") }
        }
    }

    runCase("N09", "NATIVE", "Populated folder: 40 large JPEGs stay responsive, newest first, originals untouched") {
        let folder = makeFolder("large")
        let started = Date()
        writeLargeSet(count: 40, in: folder)
        say("     generated 40 x ~5000x3500 JPEGs in \(String(format: "%.1f", Date().timeIntervalSince(started)))s")
        let sample = (1...40).filter { $0 % 13 == 1 }.map { folder.appendingPathComponent(String(format: "large-%02d.jpg", $0)) }
        let hashes = sample.map(sha)

        let host = Host(folder: nil)
        let window = host.showAssistant()
        var gaps: [Double] = []
        var last = Date()
        let timer = Timer.scheduledTimer(withTimeInterval: 0.02, repeats: true) { _ in gaps.append(Date().timeIntervalSince(last)); last = Date() }
        host.manager.setWatchedFolder(folder)
        waitFor("40 photos listed and scan finished", 180) { host.manager.photos.count == 40 && !host.manager.isRefreshing }
        timer.invalidate()
        let stallLimit = 0.75
        let worst = gaps.max() ?? 0
        say("     worst main-thread stall during scan: \(String(format: "%.3f", worst))s (limit \(stallLimit)s)")
        expect(worst < stallLimit, "main thread stalled \(String(format: "%.2f", worst))s during the scan")
        expect(names(host.manager) == (1...40).reversed().map { String(format: "large-%02d.jpg", $0) }, "order is not newest first")
        expect(!axActive || hasText(window, "large-40.jpg"), "newest large photo not shown in the assistant")
        expect(zip(sample, hashes).allSatisfy { sha($0) == $1 }, "a large original changed")
        var usage = rusage(); getrusage(RUSAGE_SELF, &usage)
        let peakMB = Int(usage.ru_maxrss) / 1_048_576
        say("     peak resident memory: \(peakMB) MB")
        expect(peakMB < 2_500, "peak memory \(peakMB) MB")
        host.close()
    }

    runCase("N10", "NATIVE", "Single-display fallback (real AppDelegate window setup)") {
        expectCenteringGeometry()
        guard NSScreen.screens.count == 1 else { throw Skip(reason: "\(NSScreen.screens.count) displays attached; needs exactly one. Run with only the built-in display to qualify.") }
        let delegate = AppDelegate()
        delegate.sonyCameraManager = SonyCameraManager()
        delegate.setupWindows()
        expect(delegate.assistantWindow.isVisible, "assistant window not visible")
        expect(delegate.guestWindow == nil || delegate.guestWindow?.isVisible == false, "guest window shown with one display")
        expect(NSScreen.screens[0].visibleFrame.contains(delegate.assistantWindow.frame), "assistant \(delegate.assistantWindow.frame) not inside primary visible \(NSScreen.screens[0].visibleFrame)")
        delegate.assistantWindow.orderOut(nil)
    }

    runCase("N11", "NATIVE", "Dual-display placement (real AppDelegate window setup)") {
        expectCenteringGeometry()
        guard NSScreen.screens.count > 1 else { throw Skip(reason: "only one display attached; connect the TV and rerun") }
        let delegate = AppDelegate()
        delegate.sonyCameraManager = SonyCameraManager()
        delegate.setupWindows()
        defer { delegate.guestWindow?.orderOut(nil); delegate.assistantWindow.orderOut(nil) }
        let secondary = NSScreen.screens[1].frame
        expect(delegate.guestWindow?.frame == secondary, "guest frame \(String(describing: delegate.guestWindow?.frame)) != secondary \(secondary)")
        expect(delegate.guestWindow?.isVisible == true, "guest window hidden")
        expect(NSScreen.screens[0].visibleFrame.contains(delegate.assistantWindow.frame), "assistant window \(delegate.assistantWindow.frame) not inside primary visible frame \(NSScreen.screens[0].visibleFrame)")
        let guestFrame = delegate.guestWindow?.frame
        delegate.refreshDisplayLayout()
        expect(delegate.guestWindow?.frame == guestFrame, "second refresh moved or recreated the guest window")
        delegate.assistantWindow.setFrameOrigin(NSPoint(x: secondary.midX, y: secondary.midY))
        delegate.refreshDisplayLayout()
        expect(NSScreen.screens[0].visibleFrame.contains(delegate.assistantWindow.frame), "refresh did not return assistant to primary: \(delegate.assistantWindow.frame)")
    }

    runCase("N12", "NATIVE", "Historical grids and synchronized preview keep photo identities across arrivals and removals") {
        let folder = makeFolder("browsing")
        for n in 1...9 { writeNumbered(n, in: folder) }
        let host = Host(folder: folder)
        defer { host.close() }
        waitFor("nine browsing photos", 10) { host.manager.photos.count == 9 && !host.manager.isRefreshing }
        let photos = host.manager.photos
        var state = PhotoPresentation()
        expect(state.gridPhotos(in: photos) == Array(photos.prefix(4)), "default grid is not latest four")
        state.showOlderGrid(in: photos)
        expect(state.gridPhotos(in: photos) == Array(photos[4..<8]), "previous grid is not the preceding four")
        let page = state.gridPhotos(in: photos)
        state.showOlderGrid(in: photos)
        expect(state.gridPhotos(in: photos) == [photos[8]] && state.olderGrid(in: photos).isEmpty, "partial last page or older boundary is wrong")
        state.showNewerGrid(in: photos)
        expect(state.gridPhotos(in: photos) == page, "next grid did not return to the same four")
        state.showNewerGrid(in: photos)
        expect(state.historicalGrid == nil, "next grid did not return to live latest")

        host.manager.presentation.showOlderGrid(in: photos)
        let guest = host.showGuest(width: 800, height: 600)
        let classes = page.map { classify(palette[(Int($0.url.lastPathComponent.split(separator: "-")[1])! - 1) % 5]) }
        guestExpectations(host.manager, classes, guest, label: "historical grid")
        writeNumbered(10, in: folder)
        waitFor("arrival while browsing", 8) { host.manager.photos.count == 10 }
        expect(host.manager.presentation.gridPhotos(in: host.manager.photos) == page, "arrival shifted the historical grid")
        guestExpectations(host.manager, classes, guest, label: "historical grid after arrival")

        let selected = photos[5]
        host.manager.showPreview(selected)
        waitFor("full-screen preview decoded", 8) { host.manager.previewImage != nil }
        expect(host.manager.presentation.previewPhoto == selected, "preview opened a different photo")
        let bitmap = rep(of: guest.contentView!)
        expect(sampleClass(bitmap, view: guest.contentView!, rect: guest.contentView!.bounds) == classes[1], "guest did not render the selected preview")
        writeNumbered(11, in: folder)
        waitFor("arrival during preview", 8) { host.manager.photos.count == 11 }
        expect(host.manager.presentation.previewPhoto == selected, "new arrival retargeted preview")
        host.manager.movePreview(by: 1)
        expect(host.manager.presentation.previewPhoto == photos[6], "right navigation did not move to the next older photo")
        host.manager.movePreview(by: -1)
        expect(host.manager.presentation.previewPhoto == selected, "left navigation did not return to the selected photo")
        host.manager.dismissPreview()
        expect(host.manager.presentation.gridPhotos(in: host.manager.photos) == page, "closing preview changed the historical grid")
        guestExpectations(host.manager, classes, guest, label: "grid after preview dismissal")

        state.showPreview(photos[0], in: photos)
        expect(!state.movePreview(by: -1) && state.previewPhoto == photos[0], "preview moved past the newest boundary")
        state.showPreview(photos[8], in: photos)
        expect(!state.movePreview(by: 1) && state.previewPhoto == photos[8], "preview moved past the oldest boundary")
        state.showPreview(selected, in: photos)
        state.reconcile(with: photos.filter { $0 != photos[0] })
        expect(state.previewPhoto == selected, "removing a neighbor retargeted preview")
        state.reconcile(with: photos.filter { $0 != selected })
        expect(state.previewPhoto == nil, "removing selected preview left a stale photo visible")
        state.showOlderGrid(in: photos)
        state.reconcile(with: photos.filter { $0 != photos[5] })
        expect(state.gridPhotos(in: photos) == page.filter { $0 != photos[5] }, "historical page retained a removed revision or added unrelated photos")
        state.reconcile(with: [])
        expect(state.historicalGrid == nil && state.previewPhoto == nil, "folder change retained presentation state")

        let original = sha(selected.url)
        let decoded = selected.previewCGImage()
        if case .success(let image) = decoded {
            expect(max(image.width, image.height) <= 2560 && image.width == 640, "preview upscaled or exceeded its pixel cap")
        } else { failures.append("valid source did not decode for preview") }
        expect(sha(selected.url) == original, "preview modified the original")
        let largeURL = folder.appendingPathComponent("large-preview.jpg")
        let largeContext = makeContext(4000, 3000)
        draw(largeContext, width: 4000, height: 3000, background: palette[0], label: nil)
        writeImage(largeContext.makeImage()!, to: largeURL, type: .jpeg)
        let largeOriginal = sha(largeURL)
        if case .success(let image) = PhotoModel(url: largeURL)?.previewCGImage() {
            expect(max(image.width, image.height) == 2560, "large preview did not downsample to its 2560-pixel cap")
        } else { failures.append("large source did not decode for preview") }
        expect(sha(largeURL) == largeOriginal, "large preview changed the original")
        writeNumbered(2, in: folder, name: selected.url.lastPathComponent, color: 1)
        if case .failure(.changed) = selected.previewCGImage() {} else { failures.append("preview accepted replaced bytes") }
        try! FileManager.default.removeItem(at: selected.url)
        if case .failure(.unavailable) = selected.previewCGImage() {} else { failures.append("preview accepted a missing source") }
    }

    runCase("N13", "NATIVE", "Assistant preview, grid paging, and multi-selection handlers (stub Messages)") {
        try requireAX()
        let folder = makeFolder("feedback-ui")
        for n in 1...8 { writeNumbered(n, in: folder) }
        let host = Host(folder: folder)
        defer { host.close() }
        let window = host.showAssistant(width: 1024, height: 900)
        waitFor("eight UI photos", 10) { host.manager.photos.count == 8 && hasText(window, "photo-8-blue.jpg") }
        press(window, "Older 4")
        waitFor("historical page via button") { host.manager.presentation.historicalGrid?.count == 4 }
        expect(host.manager.presentation.historicalGrid == Array(host.manager.photos[4..<8]), "Older 4 handler showed the wrong page")
        press(window, "Newer 4")
        waitFor("live page via button") { host.manager.presentation.historicalGrid == nil }
        press(window, "Preview photo-8-blue.jpg")
        waitFor("thumbnail opens preview") { host.manager.presentation.previewPhoto == host.manager.photos[0] && host.manager.previewImage != nil }
        let chosen = host.manager.presentation.previewPhoto
        let key = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber,
                                  context: nil, characters: "\u{f703}", charactersIgnoringModifiers: "\u{f703}", isARepeat: false, keyCode: 124)!
        window.sendEvent(key)
        guard waitFor("Right Arrow renders the older preview", 6, {
            host.manager.presentation.previewPhoto == host.manager.photos[1] && host.manager.previewImage != nil && hasText(window, "Photo preview")
        }) else { dumpTree(window); return }
        press(window, "Photo preview")
        waitFor("clicking photo dismisses preview") { host.manager.presentation.previewPhoto == nil }
        press(window, "Preview photo-8-blue.jpg")
        waitFor("preview for Escape check") { host.manager.presentation.previewPhoto != nil && host.manager.previewImage != nil && hasText(window, "Photo preview") }
        let escape = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber,
                                     context: nil, characters: "\u{1b}", charactersIgnoringModifiers: "\u{1b}", isARepeat: false, keyCode: 53)!
        window.sendEvent(escape)
        waitFor("Escape closes preview") { host.manager.presentation.previewPhoto == nil }
        expect(chosen != nil, "no initial preview was captured")

        press(window, "Select photo-8-blue.jpg")
        press(window, "Select photo-7-green.jpg")
        waitFor("two selected photos") { hasText(window, "Open Draft (2)") }
        stub.reset()
        press(window, "Open Draft (2)")
        waitFor("batch sheet") { window.attachedSheet != nil && hasText(window, "2 photos selected") }
        writeNumbered(9, in: folder)
        waitFor("arrival while batch sheet open") { host.manager.photos.count == 9 }
        press(window, "Open Without Number", sheetsOnly: true)
        waitFor("one draft with two captured photos") { stub.shares.count == 2 && window.attachedSheet == nil }
        expect(stub.order == ["share"] && stub.prints.isEmpty, "batch used multiple drafts or printed")
        expect(stub.shares.map(\.name) == ["photo-8-blue.jpg", "photo-7-green.jpg"], "arrival retargeted batch selection")
        press(window, "Clear Selection")
        waitFor("selection cleared") { !hasText(window, "Clear Selection") }
    }

    runCase("N14", "NATIVE", "Batch identity, all-or-nothing attachments, draft shape, and local 20-recipient cache") {
        let folder = makeFolder("batch")
        let urls = (1...3).map { writeNumbered($0, in: folder) }
        let photos = urls.map { PhotoModel(url: $0)! }
        let originals = urls.map(sha)
        var done = false, error: PhotoSourceError?
        var readsOnMain = false
        stub.reset()
        PhotoModel.perform(photos: [photos[2], photos[0]], print: false, share: true, recipient: "+15550000001", sinks: stub.sinks,
                           read: { url in readsOnMain = readsOnMain || Thread.isMainThread; return try? Data(contentsOf: url) }) {
            expect(Thread.isMainThread, "batch completed off main")
            error = $0; done = true
        }
        waitFor("batch completed") { done }
        expect(error == nil && !readsOnMain, "batch failed or read source files on main")
        expect(stub.order == ["share"] && stub.prints.isEmpty, "batch did not use a single digital-only draft")
        expect(stub.shares.map(\.name) == [urls[2].lastPathComponent, urls[0].lastPathComponent], "batch changed captured order")
        expect(stub.shares.allSatisfy { $0.recipient == "+15550000001" }, "batch recipient was not preserved")

        let attachments = stub.shares.map { MessageAttachment(data: $0.data, name: "same-name.jpg") }
        let copies = MessageManager.shared.attachmentURLs(for: attachments, stripGPS: true)
        defer { copies?.forEach { try? FileManager.default.removeItem(at: $0.deletingLastPathComponent()) } }
        expect(copies?.count == 2 && Set(copies ?? []).count == 2, "same-named batch attachments collided")
        expect(copies?.allSatisfy { !MessageManager.containsGPS(at: $0) } == true, "batch attachment bypassed GPS stripping")
        if let copies {
            let items = MessageManager.draftItems(text: "Synthetic draft", attachments: copies)
            expect(items.count == 3 && items[0] as? String == "Synthetic draft" && Array(items.dropFirst()).compactMap { $0 as? URL } == copies,
                   "draft shape is not one text followed by every attachment")
            expect(MessageManager.draftItems(text: nil, attachments: copies).compactMap { $0 as? URL } == copies, "blank draft lost attachments")
        }
        let attachmentRoot = ownedRoot.appendingPathComponent("attachments/PhotoBoothAttract-messages")
        let before = Set((try? FileManager.default.contentsOfDirectory(atPath: attachmentRoot.path)) ?? [])
        let bad = MessageManager.shared.attachmentURLs(for: [attachments[0], MessageAttachment(data: Data([0, 1, 2]), name: "broken.jpg")], stripGPS: true)
        expect(bad == nil, "failed batch produced partial attachments")
        expect(Set((try? FileManager.default.contentsOfDirectory(atPath: attachmentRoot.path)) ?? []) == before, "failed batch leaked unused attachment directories")
        expect(zip(urls, originals).allSatisfy { sha($0) == $1 }, "batch preparation modified original photos")

        writeNumbered(4, in: folder, name: urls[1].lastPathComponent)
        stub.reset(); done = false; error = nil
        PhotoModel.perform(photos: [photos[0], photos[1]], print: false, share: true, sinks: stub.sinks) { error = $0; done = true }
        waitFor("stale batch rejected") { done }
        expect(error == .changed && stub.shares.isEmpty, "stale member allowed a partial or wrong draft")
        try! FileManager.default.removeItem(at: urls[1])
        done = false; error = nil
        PhotoModel.perform(photos: [photos[0], photos[1]], print: false, share: true, sinks: stub.sinks) { error = $0; done = true }
        waitFor("missing batch rejected") { done }
        expect(error == .unavailable && stub.shares.isEmpty, "missing member allowed a partial draft")
        let failedSink = ActionSinks(print: { _, _ in true }, share: { _, _, completion in completion(.messageFailed) })
        done = false; error = nil
        PhotoModel.perform(photos: [photos[0]], print: false, share: true, sinks: failedSink) { error = $0; done = true }
        waitFor("share failure propagated") { done }
        expect(error == .messageFailed, "share failure became success")
        done = false; error = nil
        PhotoModel.perform(photos: [photos[0]], print: true, share: true, recipient: "+", sinks: stub.sinks) { error = $0; done = true }
        expect(done && error == .invalidRecipient && stub.prints.isEmpty && stub.shares.isEmpty, "invalid recipient triggered printing or sharing")

        let domain = "org.photoboothattract.recents-test.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: domain)!
        defer { defaults.removePersistentDomain(forName: domain) }
        let history = RecentRecipients(defaults: defaults)
        let numbers = (1...21).map { String(format: "+1555000%04d", $0) }
        numbers.forEach(history.record)
        expect(history.numbers == Array(numbers.reversed().prefix(20)), "history is not newest-first and capped at exactly 20")
        history.record("+1 (555) 000-0002")
        expect(history.numbers.first == numbers[1] && history.numbers.count == 20 && Set(history.numbers).count == 20, "formatted repeat was not deduplicated/promoted")
        expect(RecentRecipients(defaults: defaults).numbers == history.numbers, "recent numbers did not persist")
        for badNumber in ["", "+", "++1555", "1555+", "abc", "555ext2"] {
            expect(MessageManager.normalizedPhoneNumber(badNumber) == nil, "invalid phone number accepted")
        }
        history.clear()
        expect(history.numbers.isEmpty && defaults.object(forKey: RecentRecipients.key) == nil && RecentRecipients(defaults: defaults).numbers.isEmpty, "clear did not remove persistent recipient cache")

        let handoffHistory = RecentRecipients(defaults: defaults)
        var serviceAvailable = true
        var serviceCanPerform = true
        var handedOffRecipients: [String?] = []
        var handedOffFiles: [URL] = []
        defer { handedOffFiles.forEach { try? FileManager.default.removeItem(at: $0.deletingLastPathComponent()) } }
        let manager = MessageManager(recentRecipients: handoffHistory) {
            guard serviceAvailable else { return nil }
            return MessageManager.DraftService(
                canPerform: { _ in serviceCanPerform },
                perform: { items, recipient in
                    handedOffRecipients.append(recipient)
                    handedOffFiles.append(contentsOf: items.compactMap { $0 as? URL })
                }
            )
        }
        let validAttachment = MessageAttachment(data: try! Data(contentsOf: photos[0].url), name: photos[0].url.lastPathComponent)
        func runDraft(_ attachments: [MessageAttachment], phoneNumber: String?, label: String) -> PhotoSourceError? {
            var finished = false
            var result: PhotoSourceError?
            manager.prepareDraft(attachments: attachments, phoneNumber: phoneNumber) {
                result = $0
                finished = true
            }
            waitFor(label) { finished }
            return result
        }

        expect(runDraft([validAttachment], phoneNumber: "+1 (555) 000-0001", label: "addressed handoff 1") == nil, "addressed handoff failed")
        expect(manager.recentRecipients.numbers == [numbers[0]] && handedOffRecipients.last == numbers[0], "addressed handoff did not record normalized recipient")
        expect(runDraft([validAttachment], phoneNumber: "+15550000002", label: "addressed handoff 2") == nil, "second addressed handoff failed")
        expect(runDraft([validAttachment], phoneNumber: "+1 (555) 000-0001", label: "formatted repeat handoff") == nil, "repeat handoff failed")
        expect(manager.recentRecipients.numbers == [numbers[0], numbers[1]], "handoff did not order newest-first and deduplicate")
        expect(runDraft([validAttachment], phoneNumber: nil, label: "recipient-free handoff") == nil, "recipient-free handoff failed")
        expect(manager.recentRecipients.numbers == [numbers[0], numbers[1]], "recipient-free handoff added a recent number")

        serviceAvailable = false
        expect(runDraft([validAttachment], phoneNumber: "+15550000003", label: "unavailable service") == .messageFailed, "unavailable service did not fail")
        expect(manager.recentRecipients.numbers == [numbers[0], numbers[1]], "unavailable service recorded a recent number")
        serviceAvailable = true

        serviceCanPerform = false
        expect(runDraft([validAttachment], phoneNumber: "+15550000004", label: "canPerform false") == .messageFailed, "canPerform=false did not fail")
        expect(manager.recentRecipients.numbers == [numbers[0], numbers[1]], "canPerform=false recorded a recent number")
        serviceCanPerform = true

        let corruptAttachment = MessageAttachment(data: Data("not-an-image".utf8), name: "corrupt.jpg")
        expect(runDraft([corruptAttachment], phoneNumber: "+15550000005", label: "corrupt attachment") == .messageFailed, "corrupt attachment did not fail")
        expect(manager.recentRecipients.numbers == [numbers[0], numbers[1]], "failed attachment preparation recorded a recent number")
        expect(runDraft([validAttachment], phoneNumber: "not-a-number", label: "invalid recipient") == .invalidRecipient, "invalid recipient did not fail")
        expect(manager.recentRecipients.numbers == [numbers[0], numbers[1]], "invalid recipient recorded a recent number")
        manager.recentRecipients.clear()
    }

    runCase("N15", "NATIVE", "UI polish: cooperative chrome hidden, conditional selection bar, guest preview chrome-free, non-stretching buttons") {
        try requireAX()
        let folder = makeFolder("polish")
        for n in 1...3 { writeNumbered(n, in: folder) }
        let host = Host(folder: folder)
        defer { host.close() }
        let window = host.showAssistant(width: 1024, height: 768)
        waitFor("polish rows listed", 8) { host.manager.photos.count == 3 && hasText(window, "photo-3-blue.jpg") }

        expect(!hasText(window, "Camera: Cooperative"), "Cooperative camera pill should be hidden in Assistant window")
        expect(!hasText(window, "Clear Selection") && !hasText(window, "Open Draft ("), "multi-selection bar should be absent at 0 selected")

        let widePrintDigital = nodes(window, "Print & Digital", role: kAXButtonRole)
        let widePrintOnly = nodes(window, "Print Only", role: kAXButtonRole)
        let wideDigitalOnly = nodes(window, "Digital Only", role: kAXButtonRole)
        expect(widePrintDigital.count == 3 && widePrintOnly.count == 3 && wideDigitalOnly.count == 3, "expected 3 action button triplets at 1024 pt")
        expect((widePrintDigital + widePrintOnly + wideDigitalOnly).allSatisfy { $0.frame.width > 60 && $0.frame.width <= 160 && $0.frame.height >= 28 },
               "row action buttons stretched or collapsed at 1024 pt: \((widePrintDigital + widePrintOnly + wideDigitalOnly).map { $0.frame.size })")

        press(window, "Select photo-3-blue.jpg")
        press(window, "Select photo-2-green.jpg")
        waitFor("conditional selection bar shown") { hasText(window, "Open Draft (2)") && hasText(window, "Clear Selection") }
        press(window, "Clear Selection")
        waitFor("conditional selection bar hidden again") { !hasText(window, "Clear Selection") && !hasText(window, "Open Draft (") }

        window.setContentSize(NSSize(width: 480, height: 768))
        spin(0.4)
        let narrowPrintDigital = nodes(window, "Print & Digital", role: kAXButtonRole).sorted { $0.frame.minY < $1.frame.minY }
        let narrowPrintOnly = nodes(window, "Print Only", role: kAXButtonRole).sorted { $0.frame.minY < $1.frame.minY }
        let narrowDigitalOnly = nodes(window, "Digital Only", role: kAXButtonRole).sorted { $0.frame.minY < $1.frame.minY }
        expect(narrowPrintDigital.count == 3 && narrowPrintOnly.count == 3 && narrowDigitalOnly.count == 3, "action buttons missing at 480 pt")
        if let a = narrowPrintDigital.first, let b = narrowPrintOnly.first, let c = narrowDigitalOnly.first {
            expect(!a.frame.intersects(b.frame) && !b.frame.intersects(c.frame) && !a.frame.intersects(c.frame),
                   "narrow row action buttons overlap: \(a.frame), \(b.frame), \(c.frame)")
            expect(a.frame.height >= 28 && b.frame.height >= 28 && c.frame.height >= 28,
                   "narrow row action buttons below minimum hit target height")
            let windowAXFrame = CGRect(
                x: window.frame.minX,
                y: NSScreen.screens[0].frame.height - window.frame.maxY,
                width: window.frame.width,
                height: window.frame.height
            )
            expect([a, b, c].allSatisfy { $0.frame.minX >= windowAXFrame.minX - 1 && $0.frame.maxX <= windowAXFrame.maxX + 1 },
                   "narrow row action buttons extend outside 480 pt window \(windowAXFrame): \([a.frame, b.frame, c.frame])")
        }
        if let selectNode = nodes(window, "Select photo-3-blue.jpg", role: kAXButtonRole).first,
           let badgeNode = nodes(window, "1").first(where: { $0.role == "AXStaticText" && $0.label == "1" }) {
            expect(!selectNode.frame.intersects(badgeNode.frame), "selection checkbox overlaps badge 1 at 480 pt: \(selectNode.frame) vs \(badgeNode.frame)")
        }

        let guest = host.showGuest(width: 800, height: 600)
        let selected = host.manager.photos[0]
        try! FileManager.default.removeItem(at: selected.url)
        host.manager.showPreview(selected)
        waitFor("preview error populated on missing file", 6) { host.manager.previewError != nil }
        spin(0.3)
        expect(!hasText(guest, "Close preview") && !hasText(guest, "Newer photo") && !hasText(guest, "Older photo"),
               "Guest TV preview exposed interactive hover controls")
        expect(!hasText(guest, "no longer available") && !hasText(guest, "Close the preview"),
               "Guest TV preview exposed assistant-directed error prose")
        expect(nodes(guest, "", role: kAXButtonRole).isEmpty, "Guest TV preview exposed interactive buttons")
        host.manager.dismissPreview()
    }
}

// MARK: - App tier (launched, isolated copy of the supplied app; Accessibility)

func axValue(_ e: AXUIElement, _ name: String) -> CFTypeRef? {
    var value: CFTypeRef?
    return AXUIElementCopyAttributeValue(e, name as CFString, &value) == .success ? value : nil
}

func axStrings(_ e: AXUIElement, depth: Int = 0, into out: inout [String]) {
    guard depth < 30 else { return }
    for name in [kAXValueAttribute, kAXTitleAttribute, kAXDescriptionAttribute] {
        if let s = axValue(e, name) as? String, !s.isEmpty { out.append(s) }
    }
    for child in (axValue(e, kAXChildrenAttribute) as? [AXUIElement]) ?? [] { axStrings(child, depth: depth + 1, into: &out) }
}

func axFrame(_ e: AXUIElement) -> CGRect? {
    var origin = CGPoint.zero, size = CGSize.zero
    guard let p = axValue(e, kAXPositionAttribute), let s = axValue(e, kAXSizeAttribute),
          AXValueGetValue(p as! AXValue, .cgPoint, &origin), AXValueGetValue(s as! AXValue, .cgSize, &size) else { return nil }
    return CGRect(origin: origin, size: size)
}

final class AppInstance {
    let root: URL, home: URL, bundleID: String, executable: URL
    var process: Process?
    var element: AXUIElement { AXUIElementCreateApplication(process!.processIdentifier) }

    /// A throwaway copy with its own bundle identifier, so preferences and window state are separate; the supplied app is never touched.
    init?(app: URL, info: [String: Any]) {
        bundleID = "org.photoboothattract.coreui.\(UUID().uuidString.prefix(8).lowercased())"
        root = makeFolder("app-home")
        home = root.appendingPathComponent("home", isDirectory: true)
        let copy = root.appendingPathComponent("PhotoBoothAttract.app")
        executable = copy.appendingPathComponent("Contents/MacOS/\(info["CFBundleExecutable"] as! String)")
        ownedPrefsDomains.append(bundleID)
        do {
            try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
            try FileManager.default.copyItem(at: app, to: copy)
            let plistURL = copy.appendingPathComponent("Contents/Info.plist")
            var plist = NSDictionary(contentsOf: plistURL) as! [String: Any]
            plist["CFBundleIdentifier"] = bundleID
            try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0).write(to: plistURL)
            let sign = Process()
            sign.executableURL = URL(fileURLWithPath: "/usr/bin/codesign")
            sign.arguments = ["--force", "--deep", "--sign", "-", copy.path]
            sign.standardError = FileHandle.nullDevice
            try sign.run(); sign.waitUntilExit()
            guard sign.terminationStatus == 0 else { throw Skip(reason: "codesign of the isolated copy failed (status \(sign.terminationStatus))") }
        } catch {
            failures.append("could not prepare the isolated app copy: \(error)")
            return nil
        }
    }

    /// A bookmark in the copy's own preferences domain seeds the saved folder.
    func seed(folder: URL?) {
        guard let folder, let defaults = UserDefaults(suiteName: bundleID) else { return }
        defaults.set(try! folder.bookmarkData(), forKey: "watchedFolderBookmark")
        defaults.synchronize()
    }

    func launch() -> Bool {
        let p = Process()
        p.executableURL = executable
        p.environment = ["HOME": home.path, "CFFIXED_USER_HOME": home.path, "TMPDIR": root.path + "/tmp/", "PATH": "/usr/bin:/bin"]
        p.standardOutput = FileHandle.nullDevice; p.standardError = FileHandle.nullDevice
        try? FileManager.default.createDirectory(at: root.appendingPathComponent("tmp"), withIntermediateDirectories: true)
        do { try p.run() } catch { failures.append("could not launch the app: \(error.localizedDescription)"); return false }
        process = p; ownedProcess = p
        if waitFor("app window appears", 20, { !windows().isEmpty }) { return true }
        quit()
        return false
    }

    func windows() -> [(title: String, frame: CGRect?)] {
        ((axValue(element, kAXWindowsAttribute) as? [AXUIElement]) ?? []).map { ((axValue($0, kAXTitleAttribute) as? String) ?? "", axFrame($0)) }
    }

    func strings() -> [String] { var out: [String] = []; axStrings(element, into: &out); return out }
    func has(_ needle: String) -> Bool { strings().contains { $0.contains(needle) } }
    func count(_ needle: String) -> Int { strings().filter { $0 == needle }.count }

    func pressButton(containing needle: String) -> Bool {
        func walk(_ e: AXUIElement, _ depth: Int) -> AXUIElement? {
            guard depth < 30 else { return nil }
            if [kAXButtonRole, kAXMenuButtonRole, kAXPopUpButtonRole, kAXMenuItemRole].contains((axValue(e, kAXRoleAttribute) as? String) ?? ""),
               [kAXTitleAttribute, kAXDescriptionAttribute, kAXHelpAttribute].contains(where: { (axValue(e, $0) as? String)?.contains(needle) == true }) { return e }
            for child in (axValue(e, kAXChildrenAttribute) as? [AXUIElement]) ?? [] { if let hit = walk(child, depth + 1) { return hit } }
            return nil
        }
        guard let button = walk(element, 0) else { return false }
        return AXUIElementPerformAction(button, kAXPressAction as CFString) == .success
    }

    func quit() {
        guard let p = process else { return }
        p.terminate()
        if !waitFor("owned app instance exits", 8, { !p.isRunning }) { kill(p.processIdentifier, SIGKILL) }
        process = nil; ownedProcess = nil
    }
}

func accessibilityTrusted() -> Bool {
    if simulateNoAX { return false }
    return AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue(): promptAX] as CFDictionary)
}

let missingAccessibility = "Accessibility permission is not granted. In System Settings > Privacy & Security > Accessibility, switch on the app that started this runner (Terminal), then rerun; or rerun with --prompt-accessibility to show the system prompt."

func appCases(app: URL?, info: [String: Any]?) {
    guard let app, let info else {
        for (id, title) in [("A01", "Actual-app launch, empty state, display lifecycle"), ("A02", "Actual-app saved-folder restoration, live arrivals, incomplete write, replacement, disappearance, refresh"),
                            ("A03", "Actual-app folder switch (relaunch on a second saved folder)"), ("A04", "Operator preferences and log untouched"),
                            ("A05", "Actual-app full-screen preview and batch sheet; never prints or opens Messages")] {
            runCase(id, "APP", title) { throw Skip(reason: "no app bundle supplied (--app \"path/to/PhotoBooth Assistant.app\")") }
        }
        return
    }
    let trusted = accessibilityTrusted()
    let realPrefs = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Preferences/\(info["CFBundleIdentifier"] as! String).plist")
    let before = (fingerprint(realPrefs), fingerprint(realLog))

    runCase("A01", "APP", "Actual-app launch, empty state, display lifecycle") {
        guard trusted else { throw Skip(reason: missingAccessibility) }
        guard let instance = AppInstance(app: app, info: info) else { return }
        guard instance.launch() else { return }
        defer { instance.quit() }
        waitFor("empty-state message", 10) { instance.has("Choose a folder to watch for new photos.") }
        if let displayName = info["CFBundleDisplayName"] as? String ?? info["CFBundleName"] as? String {
            expect(instance.has("About \(displayName)"), "About menu does not use the app display name")
            expect(instance.has("Quit \(displayName)"), "Quit menu does not use the app display name")
        }
        let titles = instance.windows().map { $0.title }
        expect(titles.contains("PhotoBooth Assistant"), "assistant window missing: \(titles)")
        let primary = NSScreen.screens[0]
        let primaryAX = CGRect(x: primary.visibleFrame.minX, y: primary.frame.maxY - primary.visibleFrame.maxY, width: primary.visibleFrame.width, height: primary.visibleFrame.height).insetBy(dx: -2, dy: -2)
        let assistant = instance.windows().first { $0.title == "PhotoBooth Assistant" }?.frame
        expect(assistant.map(primaryAX.contains) == true, "assistant frame \(String(describing: assistant)) not inside primary (AX coordinates) \(primaryAX)")
        if NSScreen.screens.count == 1 {
            expect(!titles.contains("Guest TV") || instance.windows().first { $0.title == "Guest TV" }?.frame == nil, "guest window present on a single display")
        } else {
            waitFor("Guest TV window on the secondary display", 6) { instance.windows().contains { $0.title == "Guest TV" } }
            let guest = instance.windows().first { $0.title == "Guest TV" }?.frame
            let secondary = NSScreen.screens[1].frame
            let primaryHeight = NSScreen.screens[0].frame.height
            let expected = CGRect(x: secondary.minX, y: primaryHeight - secondary.maxY, width: secondary.width, height: secondary.height)
            expect(guest.map { abs($0.minX - expected.minX) < 2 && abs($0.minY - expected.minY) < 2 && abs($0.width - expected.width) < 2 } == true, "guest frame \(String(describing: guest)) != \(expected)")
        }
        expect(instance.process?.isRunning == true, "app exited")
    }

    runCase("A02", "APP", "Actual-app saved-folder restoration, live arrivals, incomplete write, replacement, disappearance, refresh") {
        guard trusted else { throw Skip(reason: missingAccessibility) }
        let folder = makeFolder("app-A")
        writeNumbered(1, in: folder); writeNumbered(2, in: folder)
        guard let instance = AppInstance(app: app, info: info) else { return }
        instance.seed(folder: folder)
        guard instance.launch() else { return }
        defer { instance.quit() }
        waitFor("restored folder name shown", 12) { instance.has("Watching: \(folder.lastPathComponent)") }
        waitFor("restored photos listed", 12) { instance.has("photo-1-red.jpg") && instance.has("photo-2-green.jpg") }
        writeNumbered(3, in: folder)
        waitFor("live arrival listed", 12) { instance.has("photo-3-blue.jpg") }
        let partial = folder.appendingPathComponent("partial.jpg")
        try! Data([1, 2, 3, 4, 5]).write(to: partial)
        spin(1.5)
        expect(!instance.has("partial.jpg"), "incomplete write listed")
        let whole = writeNumbered(4, in: makeFolder("app-scratch"))
        try! FileManager.default.removeItem(at: partial)
        try! FileManager.default.copyItem(at: whole, to: partial)
        waitFor("completed write listed once", 12) { instance.count("partial.jpg") == 1 }
        let target = folder.appendingPathComponent("photo-3-blue.jpg")
        try! FileManager.default.removeItem(at: target)
        writeNumbered(3, in: folder, color: 4)
        spin(2)
        expect(instance.count("photo-3-blue.jpg") == 1, "replacement left \(instance.count("photo-3-blue.jpg")) rows for one file")
        try! FileManager.default.removeItem(at: target)
        waitFor("disappearing file leaves the list", 12) { !instance.has("photo-3-blue.jpg") }
        expect(instance.pressButton(containing: "Restart file watcher"), "refresh button not found")
        spin(1)
        expect(instance.has("photo-1-red.jpg") && instance.has("partial.jpg") && !instance.has("photo-3-blue.jpg"), "refresh changed the list")
        expect(FileManager.default.fileExists(atPath: instance.home.appendingPathComponent("Library/Application Support/PhotoBoothAttract/PhotoBoothAttract.log").path),
               "app did not write its log under the isolated home")
    }

    runCase("A03", "APP", "Actual-app folder switch (relaunch on a second saved folder)") {
        guard trusted else { throw Skip(reason: missingAccessibility) }
        let folder = makeFolder("app-B")
        writeNumbered(5, in: folder)
        guard let instance = AppInstance(app: app, info: info) else { return }
        instance.seed(folder: folder)
        guard instance.launch() else { return }
        defer { instance.quit() }
        waitFor("second folder shown", 12) { instance.has("Watching: \(folder.lastPathComponent)") && instance.has("photo-5-purple.jpg") }
        expect(!instance.has("photo-1-red.jpg"), "photos from the first folder remain")
    }

    runCase("A05", "APP", "Actual-app full-screen preview and batch sheet; never prints or opens Messages") {
        guard trusted else { throw Skip(reason: missingAccessibility) }
        let folder = makeFolder("app-feedback")
        for n in 1...8 { writeNumbered(n, in: folder) }
        guard let instance = AppInstance(app: app, info: info) else { return }
        instance.seed(folder: folder)
        let recentNumber = "+15550000001"
        let defaults = UserDefaults(suiteName: instance.bundleID)!
        defaults.set([recentNumber], forKey: RecentRecipients.key)
        defaults.synchronize()
        guard instance.launch() else { return }
        defer { instance.quit() }
        waitFor("feedback photos restored", 12) { instance.has("photo-8-blue.jpg") && instance.has("photo-7-green.jpg") }
        expect(!instance.has("Camera: Cooperative"), "Cooperative camera pill visible in actual app")
        expect(!instance.has("Clear Selection"), "selection bar visible with 0 selected in actual app")
        expect(instance.pressButton(containing: "Older 4"), "older grid button missing")
        waitFor("earlier TV page") { instance.has("Guest TV: Earlier") }
        expect(instance.pressButton(containing: "Latest"), "latest grid button missing")
        waitFor("live TV page") { instance.has("Guest TV: Latest") }
        expect(instance.pressButton(containing: "Preview photo-8-blue.jpg"), "thumbnail preview button missing")
        waitFor("laptop full-screen preview") { instance.windows().contains { $0.title == "Photo Preview" } }
        let primary = NSScreen.screens[0].frame
        let expected = CGRect(x: primary.minX, y: 0, width: primary.width, height: primary.height)
        let preview = instance.windows().first { $0.title == "Photo Preview" }?.frame
        expect(preview.map { abs($0.minX - expected.minX) < 2 && abs($0.minY - expected.minY) < 2 &&
            abs($0.width - expected.width) < 2 && abs($0.height - expected.height) < 2 } == true, "laptop preview does not cover primary display: \(String(describing: preview))")
        if NSScreen.screens.count > 1 {
            let windows = (axValue(instance.element, kAXWindowsAttribute) as? [AXUIElement]) ?? []
            if let guest = windows.first(where: { axValue($0, kAXTitleAttribute) as? String == "Guest TV" }) {
                var strings: [String] = []
                axStrings(guest, into: &strings)
                expect(strings.contains("Photo preview"), "guest did not switch to shared preview")
                expect(!strings.contains("Close preview") && !strings.contains("Older photo") && !strings.contains("Newer photo"),
                       "guest TV exposed preview hover controls")
            } else { failures.append("guest window missing during preview") }
        }
        NSRunningApplication(processIdentifier: instance.process!.processIdentifier)?.activate(options: [])
        let cursor = CGEvent(source: nil)?.location
        defer {
            if let cursor { CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: cursor, mouseButton: .left)?.post(tap: .cghidEventTap) }
        }
        let mouse = CGEvent(mouseEventSource: nil, mouseType: .mouseMoved,
                            mouseCursorPosition: CGPoint(x: primary.midX, y: primary.height / 2), mouseButton: .left)
        mouse?.postToPid(instance.process!.processIdentifier)
        waitFor("actual preview hover controls") { instance.has("Close preview") && instance.has("Older photo") }
        expect(instance.pressButton(containing: "Older photo"), "actual older arrow missing")
        expect(instance.pressButton(containing: "Newer photo"), "actual newer arrow missing")
        expect(instance.pressButton(containing: "Close preview"), "actual preview X missing")
        waitFor("laptop preview closes") { !instance.windows().contains { $0.title == "Photo Preview" } }
        expect(instance.pressButton(containing: "Select photo-8-blue.jpg"), "first selection button missing")
        expect(instance.pressButton(containing: "Select photo-7-green.jpg"), "second selection button missing")
        waitFor("two selected in actual app") { instance.has("Open Draft (2)") }
        expect(instance.pressButton(containing: "Open Draft (2)"), "batch draft button missing")
        waitFor("captured batch sheet") { instance.has("2 photos selected") && instance.has("Open Without Number") }
        expect(instance.has("Recent Recipients"), "recent recipient picker missing")
        expect(instance.pressButton(containing: "Recent Recipients"), "recent picker could not open")
        waitFor("saved recent number offered") { instance.has(recentNumber) }
        expect(instance.pressButton(containing: recentNumber), "recent number could not be selected")
        waitFor("recent number fills recipient field") { instance.has(recentNumber) }
        expect(instance.pressButton(containing: "Recent Recipients"), "recent picker could not reopen")
        expect(instance.pressButton(containing: "Clear Recent Numbers"), "clear recipient cache control missing")
        waitFor("recent cache cleared from sheet") { !instance.has("Recent Recipients") }
        expect(instance.pressButton(containing: "Cancel"), "batch cancel missing")
        waitFor("batch cancelled without output") { !instance.has("Open Without Number") }
        expect(instance.process?.isRunning == true, "app exited during feedback flows")
    }

    runCase("A04", "APP", "Operator preferences and log untouched") {
        guard trusted else { throw Skip(reason: missingAccessibility) }
        let after = (fingerprint(realPrefs), fingerprint(realLog))
        expect(before == after, "operator prefs/log changed: \(before) -> \(after)")
    }
}
