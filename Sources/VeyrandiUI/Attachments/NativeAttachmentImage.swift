import Foundation
import ImageIO
import UniformTypeIdentifiers
import VeyrandiApplication

enum NativeAttachmentImage {
    static let maximumPixels = 2_400
    static let readLimit = 64 * 1024 * 1024

    static func jpeg(_ data: Data, crop: NativeCaptureCrop = .full) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maximumPixels,
        ]
        guard let full = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        let width = CGFloat(full.width), height = CGFloat(full.height)
        let area = CGRect(
            x: crop.left * width, y: crop.top * height, width: crop.width * width, height: crop.height * height
        ).integral
        let image = full.cropping(to: area) ?? full
        let output = NSMutableData()
        guard
            let destination = CGImageDestinationCreateWithData(
                output as CFMutableData, UTType.jpeg.identifier as CFString, 1, nil)
        else { return nil }
        let quality = [kCGImageDestinationLossyCompressionQuality: 0.85] as CFDictionary
        CGImageDestinationAddImage(destination, image, quality)
        return CGImageDestinationFinalize(destination) ? output as Data : nil
    }

    static func prepared(_ data: Data, type: UTType?) -> (Data, String)? {
        if type?.conforms(to: .pdf) == true { return (data, NativeAttachmentContent.pdf) }
        return jpeg(data).map { ($0, NativeAttachmentContent.jpeg) }
    }

    @concurrent
    static func file(_ url: URL) async throws -> (Data, String) {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let type = UTType(filenameExtension: url.pathExtension)
        let isPDF = type?.conforms(to: .pdf) == true
        guard let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize else {
            throw NativeAttachmentFailure.unsupported
        }
        guard size <= (isPDF ? NativeAttachmentContent.byteLimit : readLimit) else {
            throw NativeAttachmentFailure.tooLarge
        }
        guard let prepared = prepared(try Data(contentsOf: url), type: type) else {
            throw NativeAttachmentFailure.unsupported
        }
        return prepared
    }

    @concurrent
    static func photo(_ data: Data, crop: NativeCaptureCrop = .full) async -> Data? { jpeg(data, crop: crop) }

    @concurrent
    static func thumbnail(_ data: Data, pixels: Int) async -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: pixels,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }
}
