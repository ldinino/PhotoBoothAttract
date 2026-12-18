//
//  AssistantView.swift
//  PhotoBoothAttract
//
//  Created by Luciano DiNino on 2/28/26.
//


import SwiftUI

struct SheetRequest: Identifiable {
    let id = UUID()
    let photos: [PhotoModel]
    let shouldPrint: Bool
}

struct AssistantView: View {
    @EnvironmentObject var photoManager: PhotoManager
    @EnvironmentObject var sonyCameraManager: SonyCameraManager

    @State private var sheetRequest: SheetRequest?
    @State private var phoneNumber = ""
    @State private var selectedPhotoIDs: Set<UUID> = []
    @State private var showClearConfirmation = false
    @State private var showClearResultAlert = false
    @State private var clearResultTitle = ""
    @State private var clearResultMessage = ""
    @State private var showFailureAlert = false
    @State private var failureAlertTitle = ""
    @State private var failureAlertMessage = ""

    private var refreshButton: some View {
        Button {
            photoManager.refreshWatcher()
        } label: {
            if photoManager.isRefreshing {
                ProgressView()
                    .controlSize(.small)
            } else {
                Image(systemName: "arrow.clockwise")
            }
        }
        .disabled(photoManager.isRefreshing || photoManager.watchedFolderURL == nil)
        .help("Restart file watcher and re-scan folder")
        .accessibilityLabel("Restart file watcher")
    }

    private var cameraStatusChip: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(cameraStatusColor)
                .frame(width: 8, height: 8)
            Text(cameraStatusText)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(Color(NSColor.controlBackgroundColor), in: Capsule())
        .overlay(Capsule().strokeBorder(Color(NSColor.separatorColor).opacity(0.6), lineWidth: 0.5))
        .help(cameraStatusHelp)
    }

    private var cameraStatusColor: Color {
        switch sonyCameraManager.connectionStatus {
        case .connected:
            return .green
        case .failed:
            return .red
        case .notConnected:
            return .gray
        }
    }

    private var cameraStatusText: String {
        switch sonyCameraManager.connectionStatus {
        case .connected(let model):
            return "Camera (Native): \(model)"
        case .failed:
            return "Camera (Native): Connection failed"
        case .notConnected:
            return "Camera (Native): Not connected"
        }
    }

    private var cameraStatusHelp: String {
        switch sonyCameraManager.connectionStatus {
        case .connected(let model):
            return "USB camera connected (\(model))"
        case .failed(let reason):
            return reason
        case .notConnected:
            return "No USB camera is currently connected"
        }
    }

    private var emptyStateMessage: String {
        if let folderName = photoManager.watchedFolderURL?.lastPathComponent {
            return "Waiting for new photos in \(folderName)."
        }
        return "Choose a folder to watch for new photos."
    }

    @ViewBuilder
    private var watchedFolderLabel: some View {
        if let url = photoManager.watchedFolderURL {
            Label("Watching: \(url.lastPathComponent)", systemImage: "folder")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
        } else {
            Text("No folder selected")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    @ViewBuilder
    private var selectFolderButton: some View {
        if photoManager.watchedFolderURL == nil {
            Button("Select Folder…") {
                photoManager.selectFolder()
            }
            .buttonStyle(.borderedProminent)
        } else {
            Button("Select Folder…") {
                photoManager.selectFolder()
            }
            .buttonStyle(.bordered)
        }
    }

    private var deleteAllButton: some View {
        Button("Delete All Photos…", role: .destructive) {
            showClearConfirmation = true
        }
        .buttonStyle(.bordered)
        .foregroundStyle(.red)
        .disabled(photoManager.watchedFolderURL == nil || photoManager.isClearing || photoManager.isRefreshing)
        .help("Permanently delete all photos in the watched folder")
    }

    var body: some View {
        GeometryReader { geo in
            let rowWidth = max(geo.size.width - 32, 200)

            VStack(spacing: 0) {
                // MARK: - Toolbar / Header
                VStack(alignment: .leading, spacing: 8) {
                    if geo.size.width < 580 {
                        watchedFolderLabel
                        HStack(spacing: 6) {
                            selectFolderButton
                            refreshButton
                            Spacer(minLength: 8)
                            Divider()
                                .frame(height: 18)
                                .padding(.horizontal, 4)
                            deleteAllButton
                        }
                    } else {
                        HStack(spacing: 8) {
                            watchedFolderLabel

                            Spacer(minLength: 8)

                            HStack(spacing: 6) {
                                selectFolderButton
                                refreshButton
                            }
                            .fixedSize()

                            Divider()
                                .frame(height: 18)
                                .padding(.horizontal, 4)

                            deleteAllButton
                                .fixedSize()
                        }
                    }

                    if sonyCameraManager.mode == .native {
                        cameraStatusChip
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Color(NSColor.windowBackgroundColor))

                Divider()

                HStack(spacing: 8) {
                    Button("Older 4") {
                        photoManager.presentation.showOlderGrid(in: photoManager.photos)
                    }
                    .disabled(photoManager.presentation.olderGrid(in: photoManager.photos).isEmpty)
                    Button("Newer 4") {
                        photoManager.presentation.showNewerGrid(in: photoManager.photos)
                    }
                    .disabled(photoManager.presentation.historicalGrid == nil)
                    Button("Latest") {
                        photoManager.presentation.showLatestGrid()
                    }
                    .disabled(photoManager.presentation.historicalGrid == nil)
                    Spacer()
                    Text(photoManager.presentation.historicalGrid == nil ? "Guest TV: Latest" : "Guest TV: Earlier")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color(NSColor.windowBackgroundColor))

                if !selectedPhotoIDs.isEmpty {
                    Divider()

                    HStack(spacing: 10) {
                        Text("\(selectedPhotoIDs.count) selected")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                        Button("Clear Selection") { selectedPhotoIDs = [] }
                        Spacer()
                        Button("Open Draft (\(selectedPhotoIDs.count))") {
                            let selected = photoManager.photos.filter { selectedPhotoIDs.contains($0.id) }
                            guard !selected.isEmpty else { return }
                            phoneNumber = ""
                            sheetRequest = SheetRequest(photos: selected, shouldPrint: false)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color(NSColor.controlBackgroundColor))
                }

                Divider()

                // MARK: - Photo Stream
                ScrollView {
                    LazyVStack(spacing: 10) {
                        if photoManager.photos.isEmpty {
                            Text(emptyStateMessage)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.top, 48)
                                .padding(.horizontal, 24)
                        } else {
                            ForEach(photoManager.photos) { photo in
                                AssistantPhotoRow(
                                    photo: photo,
                                    number: photoManager.presentation.gridPhotos(in: photoManager.photos).firstIndex(of: photo).map { $0 + 1 },
                                    rowWidth: rowWidth,
                                    isSelected: selectedPhotoIDs.contains(photo.id),
                                    onToggleSelection: {
                                        if !selectedPhotoIDs.insert(photo.id).inserted {
                                            selectedPhotoIDs.remove(photo.id)
                                        }
                                    },
                                    onPreview: { photoManager.showPreview(photo) },
                                    onRequestSheet: { photo, wantsPrint in
                                        phoneNumber = ""
                                        sheetRequest = SheetRequest(photos: [photo], shouldPrint: wantsPrint)
                                    },
                                    onFailure: reportFailure
                                )
                            }
                        }
                    }
                    .padding(16)
                }
            }
        }
        .frame(minWidth: 480, minHeight: 400)
        .background(Color(NSColor.underPageBackgroundColor))
        .overlay {
            if photoManager.presentation.previewPhoto != nil {
                PhotoPreviewView()
            }
        }
        .overlay(alignment: .top) {
            if photoManager.isRefreshing {
                ProgressView("Refreshing…")
                    .padding(8)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
                    .padding(.top, 60)
                    .transition(.move(edge: .top).combined(with: .opacity))
            } else if photoManager.isClearing {
                ProgressView("Deleting…")
                    .padding(8)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
                    .padding(.top, 60)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.25), value: photoManager.isRefreshing)
        .animation(.easeInOut(duration: 0.25), value: photoManager.isClearing)
        .sheet(item: $sheetRequest) { request in
            PhoneNumberSheet(
                requestID: request.id,
                photos: request.photos,
                shouldPrint: request.shouldPrint,
                phoneNumber: $phoneNumber,
                sheetRequest: $sheetRequest,
                onFailure: reportFailure
            )
            .id(request.id)
        }
        .onChange(of: photoManager.photos) { _, photos in
            selectedPhotoIDs.formIntersection(photos.map(\.id))
        }
        .alert(failureAlertTitle, isPresented: $showFailureAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(failureAlertMessage)
        }
        .confirmationDialog(
            "Delete all photos in \"\(photoManager.watchedFolderURL?.lastPathComponent ?? "folder")\"?",
            isPresented: $showClearConfirmation
        ) {
            Button("Delete All", role: .destructive) {
                performClearFolder()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            let count = photoManager.photos.count
            Text("This permanently deletes all \(count) photo\(count == 1 ? "" : "s") from disk. This cannot be undone.")
        }
        .alert(clearResultTitle, isPresented: $showClearResultAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(clearResultMessage)
        }
    }

    private func reportFailure(_ error: PhotoSourceError) {
        switch error {
        case .changed:
            failureAlertTitle = "Photo Changed"
            failureAlertMessage = "This photo changed after you selected it. Nothing was printed or opened in Messages. Select it again."
        case .unavailable:
            failureAlertTitle = "Photo Unavailable"
            failureAlertMessage = "This photo is no longer available. Nothing was printed or opened in Messages."
        case .printFailed:
            failureAlertTitle = "Could Not Print"
            failureAlertMessage = "The print could not be queued. Check the printer and try again."
        case .invalidRecipient:
            failureAlertTitle = "Invalid Phone Number"
            failureAlertMessage = "Enter a valid phone number, or choose Open Without Number."
        case .messageFailed:
            failureAlertTitle = "Could Not Open Draft"
            failureAlertMessage = "The Messages draft could not be opened. Check the Error Log and try again."
        }
        showFailureAlert = true
    }

    private func performClearFolder() {
        photoManager.clearWatchedFolder { result in
            switch result {
            case .success(let count):
                clearResultTitle = "Photos Deleted"
                clearResultMessage = "Deleted \(count) photo\(count == 1 ? "" : "s")."
                showClearResultAlert = true
            case .failure(let error):
                clearResultTitle = isPartial(error) ? "Some Photos Could Not Be Deleted" : "Could Not Delete Photos"
                clearResultMessage = message(for: error)
                ErrorLog.shared.log("Clear folder: \(clearResultMessage)")
                showClearResultAlert = true
            }
        }
    }

    private func isPartial(_ error: ClearFolderError) -> Bool {
        if case .deleteFailed(let deleted, _, _) = error { return deleted > 0 }
        return false
    }

    private func message(for error: ClearFolderError) -> String {
        let folderName = photoManager.watchedFolderURL?.lastPathComponent ?? "folder"
        switch error {
        case .noFolder:
            return "No folder is selected."
        case .folderNotSafe:
            return "This folder cannot be cleared for safety (root or home directory)."
        case .enumerationFailed(let underlying):
            return "Could not list folder contents: \(underlying.localizedDescription)"
        case .deleteFailed(let deleted, let failed, let underlying):
            return "Deleted \(deleted) photo\(deleted == 1 ? "" : "s"), but \(failed) could not be deleted and remain in \"\(folderName).\" First error: \(underlying.localizedDescription)"
        }
    }
}

struct AssistantPhotoRow: View {
    let photo: PhotoModel
    let number: Int?
    let rowWidth: CGFloat
    let isSelected: Bool
    var onToggleSelection: () -> Void
    var onPreview: () -> Void
    var onRequestSheet: (PhotoModel, Bool) -> Void
    var onFailure: (PhotoSourceError) -> Void
    @State private var isPrinting = false

    private var isNarrow: Bool { rowWidth < 760 }

    private var thumbWidth: CGFloat {
        isNarrow ? 96 : 132
    }

    var body: some View {
        HStack(spacing: isNarrow ? 10 : 14) {
            Button(action: onToggleSelection) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(isSelected ? "Deselect" : "Select") \(photo.url.lastPathComponent)")
            .help("Select for a multi-photo digital draft")

            // MARK: Thumbnail
            ZStack(alignment: .topLeading) {
                Button(action: onPreview) {
                    Image(nsImage: photo.thumbnail)
                        .resizable()
                        .scaledToFit()
                        .frame(width: thumbWidth)
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .strokeBorder(Color(NSColor.separatorColor).opacity(0.5), lineWidth: 0.5)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Preview \(photo.url.lastPathComponent)")
                .help("Show full-screen preview on both displays")

                if let number {
                    Text("\(number)")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Color.accentColor, in: Capsule())
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.35), lineWidth: 0.5))
                        .padding(6)
                        .allowsHitTesting(false)
                }
            }

            if isNarrow {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        Text(photo.url.lastPathComponent)
                            .font(.subheadline.weight(.medium))
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer(minLength: 4)
                        Text(photo.timestamp, style: .time)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    actionButtons(compact: true)
                }
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Text(photo.url.lastPathComponent)
                        .font(.headline)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Text(photo.timestamp, style: .time)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(minWidth: 80, alignment: .leading)

                Spacer(minLength: 8)

                actionButtons(compact: false)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color(NSColor.controlBackgroundColor), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color(NSColor.separatorColor).opacity(0.7), lineWidth: 1)
        )
    }

    private func actionButtons(compact: Bool) -> some View {
        let primaryWidth: CGFloat = compact ? 98 : 114
        let secondaryWidth: CGFloat = compact ? 80 : 92
        let buttonHeight: CGFloat = compact ? 42 : 46

        return HStack(spacing: compact ? 6 : 8) {
            Button(action: { onRequestSheet(photo, true) }) {
                VStack(spacing: 3) {
                    HStack(spacing: 3) {
                        Image(systemName: "printer")
                        Image(systemName: "message")
                    }
                    .font(compact ? .caption : .subheadline)
                    Text("Print & Digital")
                        .font(.caption2.weight(.medium))
                        .lineLimit(1)
                }
                .frame(width: primaryWidth, height: buttonHeight)
            }
            .buttonStyle(.borderedProminent)

            Button(action: {
                isPrinting = true
                photo.perform(print: true, share: false) {
                    isPrinting = false
                    if let error = $0 { onFailure(error) }
                }
            }) {
                VStack(spacing: 3) {
                    Image(systemName: "printer")
                        .font(compact ? .caption : .subheadline)
                    Text("Print Only")
                        .font(.caption2.weight(.medium))
                        .lineLimit(1)
                }
                .frame(width: secondaryWidth, height: buttonHeight)
            }
            .buttonStyle(.bordered)
            .disabled(isPrinting)

            Button(action: { onRequestSheet(photo, false) }) {
                VStack(spacing: 3) {
                    Image(systemName: "message")
                        .font(compact ? .caption : .subheadline)
                    Text("Digital Only")
                        .font(.caption2.weight(.medium))
                        .lineLimit(1)
                }
                .frame(width: secondaryWidth, height: buttonHeight)
            }
            .buttonStyle(.bordered)
        }
    }
}

struct PhoneNumberSheet: View {
    let requestID: UUID
    let photos: [PhotoModel]
    let shouldPrint: Bool
    @Binding var phoneNumber: String
    @Binding var sheetRequest: SheetRequest?
    var onFailure: (PhotoSourceError) -> Void
    @State private var isPending = false
    @State private var printFailed = false
    @State private var hasQueuedPrint = false
    @State private var draftError: String?
    @ObservedObject private var recentRecipients = MessageManager.shared.recentRecipients

    private var primaryActionTitle: String {
        shouldPrint && !hasQueuedPrint ? "Print & Open Draft" : "Open Draft"
    }

    var body: some View {
        VStack(spacing: 16) {
            VStack(spacing: 4) {
                Text(shouldPrint ? "Print & Open Messages Draft" : "Open Messages Draft")
                    .font(.title3.weight(.semibold))

                Text(photos.count == 1 ? photos[0].url.lastPathComponent : "\(photos.count) photos selected")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 8) {
                TextField("Phone number (e.g. +15551234567)", text: $phoneNumber)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit { send() }

                if !recentRecipients.numbers.isEmpty {
                    Menu {
                        ForEach(recentRecipients.numbers, id: \.self) { number in
                            Button(number) { phoneNumber = number }
                        }
                        Divider()
                        Button("Clear Recent Numbers", role: .destructive) { recentRecipients.clear() }
                    } label: {
                        Label("Recent Recipients (\(recentRecipients.numbers.count))", systemImage: "clock.arrow.circlepath")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .menuStyle(.borderedButton)
                    .disabled(isPending)
                }
            }
            .frame(maxWidth: 360)

            if let draftError {
                Text(draftError)
                    .font(.callout)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if printFailed {
                Text("The print could not be queued, so no Messages draft was opened. Check the printer, then retry or cancel.")
                    .font(.callout)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 12) {
                Button("Cancel") {
                    sheetRequest = nil
                }
                .keyboardShortcut(.cancelAction)
                .disabled(isPending)

                Button("Open Without Number") {
                    submit(recipient: nil)
                }
                .disabled(isPending)

                Button(primaryActionTitle) {
                    send()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(isPending || phoneNumber.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(.top, 4)
        }
        .padding(24)
        .frame(minWidth: 440, idealWidth: 460)
        .interactiveDismissDisabled(isPending)
    }

    private func send() {
        let trimmed = phoneNumber.trimmingCharacters(in: .whitespaces)
        guard let number = MessageManager.normalizedPhoneNumber(trimmed) else {
            draftError = "Enter a valid phone number, or choose Open Without Number."
            ErrorLog.shared.log("Messages sheet: invalid phone number")
            return
        }
        submit(recipient: number)
    }

    private func submit(recipient: String?) {
        guard !isPending else { return }
        isPending = true
        printFailed = false
        draftError = nil
        PhotoModel.perform(photos: photos, print: shouldPrint && !hasQueuedPrint, share: true, recipient: recipient) { error in
            isPending = false
            switch error {
            case nil:
                dismissIfCurrent()
            case .printFailed:
                printFailed = true
            case .invalidRecipient:
                draftError = "Enter a valid phone number, or choose Open Without Number."
            case .messageFailed:
                hasQueuedPrint = shouldPrint
                draftError = hasQueuedPrint
                    ? "The print was queued, but the Messages draft could not be opened. Retry opens only the digital draft. Check the Error Log."
                    : "The Messages draft could not be opened. Check the Error Log, then retry or cancel."
            case .some(let error):
                dismissIfCurrent()
                onFailure(error)
            }
        }
    }

    private func dismissIfCurrent() {
        if sheetRequest?.id == requestID { sheetRequest = nil }
    }
}
