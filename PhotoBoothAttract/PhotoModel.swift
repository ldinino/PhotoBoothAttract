//
//  PhotoModel.swift
//  PhotoBoothAttract
//
//  Created by Luciano DiNino on 2/28/26.
//


import SwiftUI
import ImageIO
import CryptoKit

enum PhotoSourceError: Error {
    /// The file no longer holds the bytes this photo was created from.
    case changed
    case unavailable
    /// The print sink reported failure; nothing was shared.
    case printFailed
    case invalidRecipient
    case messageFailed
}

struct MessageAttachment {
    let data: Data
    let name: String
}

/// Where a photo's bytes go. Injected so action preparation can be exercised without printing or Messages.
struct ActionSinks {
    var print: (Data, String) -> Bool
    var share: ([MessageAttachment], String?, @escaping (PhotoSourceError?) -> Void) -> Void

    static let live = ActionSinks(
        print: { data, name in
            var succeeded = false
            PrintManager.shared.printPhoto(imageData: data, name: name) { succeeded = $0 }
            return succeeded
        },
        share: { attachments, recipient, completion in
            MessageManager.shared.prepareDraft(attachments: attachments, phoneNumber: recipient, completion: completion)
        }
    )
}

struct PhotoModel: Identifiable {
    let id = UUID()
    let url: URL
    let timestamp: Date
    let thumbnail: NSImage
    /// Hash of the exact bytes the thumbnail was decoded from.
    let digest: SHA256.Digest
    /// Orders revisions of one URL; a lower value never replaces a higher one.
    var sequence: Int

    /// Nil when the file is unreadable or not yet a complete image.
    init?(url: URL, sequence: Int = 0) {
        self.url = url
        self.sequence = sequence

        guard let data = try? Data(contentsOf: url) else { return nil }
        self.digest = SHA256.hash(data: data)

        do {
            let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
            self.timestamp = attributes[.creationDate] as? Date ?? Date()
        } catch {
            self.timestamp = Date()
        }

        // 800px max dimension is more than enough for a 2x2 grid on a 1080p TV
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 800
        ]

        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetStatus(source) == .statusComplete,
              let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            return nil
        }

        self.thumbnail = NSImage(cgImage: cgImage, size: .zero)
    }

    /// Reads the source once and returns the bytes only if they are the ones this photo shows.
    func verifiedData(read: (URL) -> Data? = { try? Data(contentsOf: $0) }) -> Result<Data, PhotoSourceError> {
        guard let data = read(url) else { return .failure(.unavailable) }
        return SHA256.hash(data: data) == digest ? .success(data) : .failure(.changed)
    }

    /// Full-screen display copy; the original stays untouched and decoding stays off main.
    func previewCGImage() -> Result<CGImage, PhotoSourceError> {
        verifiedData().flatMap { data in
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 2560
            ]
            guard let source = CGImageSourceCreateWithData(data as CFData, nil),
                  let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
                return .failure(.unavailable)
            }
            return .success(image)
        }
    }

    /// Reads and verifies off the main thread, then runs the sinks on main with those same bytes; nothing reopens the URL.
    func perform(print: Bool, share: Bool, recipient: String? = nil, sinks: ActionSinks = .live,
                 read: @escaping (URL) -> Data? = { try? Data(contentsOf: $0) },
                 completion: @escaping (PhotoSourceError?) -> Void) {
        Self.perform(photos: [self], print: print, share: share, recipient: recipient,
                     sinks: sinks, read: read, completion: completion)
    }

    /// Verifies the entire captured selection before opening one draft; a stale member blocks the batch.
    static func perform(photos: [PhotoModel], print: Bool, share: Bool, recipient: String? = nil,
                        sinks: ActionSinks = .live,
                        read: @escaping (URL) -> Data? = { try? Data(contentsOf: $0) },
                        completion: @escaping (PhotoSourceError?) -> Void) {
        guard !photos.isEmpty else {
            ErrorLog.shared.log("Photo action: no photos selected")
            completion(.messageFailed)
            return
        }
        if share, let recipient, MessageManager.normalizedPhoneNumber(recipient) == nil {
            ErrorLog.shared.log("Photo action: invalid phone number")
            completion(.invalidRecipient)
            return
        }
        DispatchQueue.global(qos: .userInitiated).async {
            var attachments: [MessageAttachment] = []
            for photo in photos {
                switch photo.verifiedData(read: read) {
                case .failure(let error):
                    DispatchQueue.main.async { completion(error) }
                    return
                case .success(let data):
                    attachments.append(MessageAttachment(data: data, name: photo.url.lastPathComponent))
                }
            }
            let prepared = attachments
            DispatchQueue.main.async {
                if print {
                    for attachment in prepared {
                        if !sinks.print(attachment.data, attachment.name) {
                            completion(.printFailed)
                            return
                        }
                    }
                }
                if share {
                    sinks.share(prepared, recipient, completion)
                } else {
                    completion(nil)
                }
            }
        }
    }
}

extension PhotoModel: Equatable {
    static func == (lhs: PhotoModel, rhs: PhotoModel) -> Bool {
        lhs.id == rhs.id
    }
}

extension PhotoModel: Hashable {
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
