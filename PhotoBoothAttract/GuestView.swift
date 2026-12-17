//
//  GuestView.swift
//  PhotoBoothAttract
//
//  Created by Luciano DiNino on 2/28/26.
//

import SwiftUI

// MARK: - Guest grid configuration

enum GuestGridConfig {
    static let watermarkKey = "guestGridWatermarkText"
    static let defaultWatermark = "SAMPLE"
}

// MARK: - Diagonal watermark overlay

struct DiagonalWatermarkOverlay: View {
    let size: CGSize
    let text: String

    private let opacity: Double = 0.30

    var body: some View {
        let diagonal = hypot(size.width, size.height)
        let characterCount = max(1, text.count)
        // Scale so the text spans ~70% of the diagonal; bold is ~0.55 pt per character
        let fontSize = (diagonal * 0.7) / (CGFloat(characterCount) * 0.55)
        let clampedSize = min(max(fontSize, 14), min(size.width, size.height) * 0.2)

        ZStack {
            Text(text)
                .font(.system(size: clampedSize, weight: .bold))
                .foregroundColor(.white.opacity(opacity))
                .rotationEffect(.degrees(-30))
        }
        .frame(width: size.width, height: size.height)
        .allowsHitTesting(false)
    }
}

// MARK: - Guest view

struct GuestWatermarkOverlay: View {
    let size: CGSize
    @AppStorage(GuestGridConfig.watermarkKey) private var storedWatermark: String = ""

    var body: some View {
        let trimmed = storedWatermark.trimmingCharacters(in: .whitespacesAndNewlines)
        DiagonalWatermarkOverlay(size: size, text: trimmed.isEmpty ? GuestGridConfig.defaultWatermark : trimmed)
    }
}

struct GuestView: View {
    @EnvironmentObject var photoManager: PhotoManager

    var body: some View {
        GeometryReader { geometry in
            let cellWidth = geometry.size.width / 2
            let cellHeight = geometry.size.height / 2
            let topFour = photoManager.presentation.gridPhotos(in: photoManager.photos)

            ZStack {
                Color.black.ignoresSafeArea()

                if topFour.isEmpty {
                    Text("Waiting for photos…")
                        .font(.system(size: 40, weight: .bold))
                        .foregroundColor(.gray)
                } else {
                    ForEach(Array(topFour.enumerated()), id: \.element.id) { index, photo in
                        GuestPhotoCell(photo: photo, number: index + 1)
                            .frame(width: cellWidth, height: cellHeight)
                            .position(x: cellWidth * (CGFloat(index % 2) + 0.5),
                                      y: cellHeight * (CGFloat(index / 2) + 0.5))
                    }
                    if photoManager.presentation.previewPhoto != nil {
                        PhotoPreviewView(isGuestDisplay: true)
                    }
                }
            }
        }
    }
}

struct GuestPhotoCell: View {
    let photo: PhotoModel
    let number: Int

    var body: some View {
        GeometryReader { cell in
            ZStack {
                Color.black

                Image(nsImage: photo.thumbnail)
                    .resizable()
                    .scaledToFit()
                    .frame(width: cell.size.width, height: cell.size.height)
                    .overlay {
                        GuestWatermarkOverlay(size: cell.size)
                    }

                VStack {
                    HStack {
                        Text("\(number)")
                            .font(.system(size: 100, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                            .shadow(color: .black.opacity(0.9), radius: 6, x: 3, y: 3)
                            .padding(24)
                        Spacer()
                    }
                    Spacer()
                }
            }
        }
        .border(Color.black, width: 3)
    }
}
