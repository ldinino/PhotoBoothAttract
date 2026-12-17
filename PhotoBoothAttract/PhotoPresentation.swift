import SwiftUI

struct PhotoPresentation {
    private(set) var historicalGrid: [PhotoModel]?
    private(set) var previewPhotos: [PhotoModel] = []
    private(set) var previewIndex = 0

    var previewPhoto: PhotoModel? {
        previewPhotos.indices.contains(previewIndex) ? previewPhotos[previewIndex] : nil
    }

    func gridPhotos(in photos: [PhotoModel]) -> [PhotoModel] {
        historicalGrid ?? Array(photos.prefix(4))
    }

    func olderGrid(in photos: [PhotoModel]) -> [PhotoModel] {
        guard let last = gridPhotos(in: photos).last,
              let index = photos.firstIndex(of: last) else { return [] }
        return Array(photos.dropFirst(index + 1).prefix(4))
    }

    mutating func showOlderGrid(in photos: [PhotoModel]) {
        let older = olderGrid(in: photos)
        if !older.isEmpty { historicalGrid = older }
    }

    mutating func showNewerGrid(in photos: [PhotoModel]) {
        guard let first = historicalGrid?.first,
              let index = photos.firstIndex(of: first) else { return }
        historicalGrid = index <= 4 ? nil : Array(photos[(index - 4)..<index])
    }

    mutating func showLatestGrid() {
        historicalGrid = nil
    }

    @discardableResult
    mutating func showPreview(_ photo: PhotoModel, in photos: [PhotoModel]) -> Bool {
        guard let index = photos.firstIndex(of: photo) else { return false }
        previewPhotos = photos
        previewIndex = index
        return true
    }

    @discardableResult
    mutating func movePreview(by offset: Int) -> Bool {
        let next = previewIndex + offset
        guard previewPhotos.indices.contains(next) else { return false }
        previewIndex = next
        return true
    }

    mutating func dismissPreview() {
        previewPhotos = []
        previewIndex = 0
    }

    mutating func reconcile(with photos: [PhotoModel]) {
        let available = Set(photos.map(\.id))
        if let grid = historicalGrid {
            let remaining = grid.filter { available.contains($0.id) }
            historicalGrid = remaining.isEmpty ? nil : remaining
        }
        if let selected = previewPhoto {
            previewPhotos.removeAll { !available.contains($0.id) }
            if let index = previewPhotos.firstIndex(of: selected) {
                previewIndex = index
            } else {
                dismissPreview()
            }
        }
    }
}

struct PhotoPreviewView: View {
    @EnvironmentObject var photoManager: PhotoManager
    var isGuestDisplay = false
    @State private var hovering = false
    @FocusState private var focused: Bool

    var body: some View {
        GeometryReader { geometry in
            if isGuestDisplay {
                ZStack {
                    Color.black
                    if photoManager.previewError == nil, let image = photoManager.previewImage {
                        Image(nsImage: image)
                            .resizable()
                            .scaledToFit()
                            .overlay { GuestWatermarkOverlay(size: geometry.size) }
                            .frame(width: geometry.size.width, height: geometry.size.height)
                    }
                }
                .frame(width: geometry.size.width, height: geometry.size.height)
                .allowsHitTesting(false)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Photo preview")
            } else {
                ZStack {
                    Color.black
                    Button(action: photoManager.dismissPreview) {
                        Group {
                            if let error = photoManager.previewError {
                                Text(error)
                                    .foregroundStyle(.white)
                                    .multilineTextAlignment(.center)
                                    .padding(60)
                            } else if let image = photoManager.previewImage {
                                Image(nsImage: image)
                                    .resizable()
                                    .scaledToFit()
                                    .overlay { GuestWatermarkOverlay(size: geometry.size) }
                            } else {
                                ProgressView("Loading preview…")
                                    .tint(.white)
                                    .foregroundStyle(.white)
                            }
                        }
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Photo preview")

                    VStack {
                        HStack {
                            Spacer()
                            Button(action: photoManager.dismissPreview) {
                                Image(systemName: "xmark")
                                    .font(.title2)
                                    .padding(12)
                            }
                            .help("Close preview (Escape)")
                            .accessibilityLabel("Close preview")
                        }
                        Spacer()
                        HStack {
                            Button { photoManager.movePreview(by: -1) } label: {
                                Image(systemName: "chevron.left")
                                    .font(.largeTitle)
                                    .padding(12)
                            }
                            .disabled(photoManager.presentation.previewIndex == 0)
                            .help("Newer photo (Left Arrow)")
                            .accessibilityLabel("Newer photo")
                            Spacer()
                            Button { photoManager.movePreview(by: 1) } label: {
                                Image(systemName: "chevron.right")
                                    .font(.largeTitle)
                                    .padding(12)
                            }
                            .disabled(photoManager.presentation.previewIndex + 1 >= photoManager.presentation.previewPhotos.count)
                            .help("Older photo (Right Arrow)")
                            .accessibilityLabel("Older photo")
                        }
                        Spacer()
                    }
                    .padding(24)
                    .buttonStyle(.borderless)
                    .foregroundStyle(.white)
                    .opacity(hovering ? 1 : 0)
                    .allowsHitTesting(hovering)
                }
                .contentShape(Rectangle())
                .onContinuousHover { phase in
                    switch phase {
                    case .active: hovering = true
                    case .ended: hovering = false
                    }
                }
                .focusable()
                .focusEffectDisabled()
                .focused($focused)
                .onKeyPress(.leftArrow) {
                    photoManager.movePreview(by: -1)
                    return .handled
                }
                .onKeyPress(.rightArrow) {
                    photoManager.movePreview(by: 1)
                    return .handled
                }
                .onKeyPress(.escape) {
                    photoManager.dismissPreview()
                    return .handled
                }
                .onAppear { focused = true }
            }
        }
        .ignoresSafeArea()
    }
}
