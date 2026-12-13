import CoreGraphics
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers
import VeyrandiApplication
import VeyrandiPersistence

@testable import VeyrandiUI

struct NativeAttachmentImageFileTests {
    private let files = NativeSelectedFiles()

    private func folder() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: "veyrandi-attachment-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private func png(width: Int, height: Int) throws -> Data {
        let context = try #require(
            CGContext(
                data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.setFillColor(CGColor(red: 0.3, green: 0.5, blue: 0.7, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        let image = try #require(context.makeImage())
        let output = NSMutableData()
        let destination = try #require(
            CGImageDestinationCreateWithData(output as CFMutableData, UTType.png.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(destination, image, nil)
        #expect(CGImageDestinationFinalize(destination))
        return output as Data
    }

    private func sparseFile(_ url: URL, size: Int) throws {
        #expect(FileManager.default.createFile(atPath: url.path, contents: nil))
        let handle = try FileHandle(forWritingTo: url)
        try handle.truncate(atOffset: UInt64(size))
        try handle.close()
    }

    private func pixels(_ data: Data) throws -> (type: String?, width: Int?, height: Int?) {
        let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
        let properties = try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
        return (
            CGImageSourceGetType(source) as String?, properties[kCGImagePropertyPixelWidth] as? Int,
            properties[kCGImagePropertyPixelHeight] as? Int
        )
    }

    @Test func pickedPhotoFileBecomesJPEG() async throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appending(path: "receipt.png")
        try png(width: 300, height: 120).write(to: url)
        let (data, contentType) = try await NativeAttachmentImage.file(url, using: files)
        #expect(contentType == "image/jpeg")
        let image = try pixels(data)
        #expect(image.type == UTType.jpeg.identifier)
        #expect(image.width == 300)
        #expect(image.height == 120)
    }

    @Test func pickedPDFStaysByteForByte() async throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appending(path: "statement.pdf")
        let pdf = Data("%PDF-1.7 synthetic statement".utf8)
        try pdf.write(to: url)
        let (data, contentType) = try await NativeAttachmentImage.file(url, using: files)
        #expect(contentType == "application/pdf")
        #expect(data == pdf)
    }

    @Test func pdfOverTheAttachmentLimitIsTooLarge() async throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let atLimit = root.appending(path: "at-limit.pdf"), over = root.appending(path: "over.pdf")
        try sparseFile(atLimit, size: NativeAttachmentContent.byteLimit)
        try sparseFile(over, size: NativeAttachmentContent.byteLimit + 1)
        #expect(try await NativeAttachmentImage.file(atLimit, using: files).0.count == 10 * 1024 * 1024)
        await #expect(throws: NativeAttachmentFailure.tooLarge) {
            try await NativeAttachmentImage.file(over, using: files)
        }
    }

    @Test func photoFileIsReadUpToItsOwnLimitBeforeConversion() async throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let notAnImage = root.appending(path: "large.jpg")
        try sparseFile(notAnImage, size: NativeAttachmentContent.byteLimit + 1)
        await #expect(throws: NativeAttachmentFailure.unsupported) {
            try await NativeAttachmentImage.file(notAnImage, using: files)
        }
        let tooLarge = root.appending(path: "huge.jpg")
        try sparseFile(tooLarge, size: NativeAttachmentImage.readLimit + 1)
        await #expect(throws: NativeAttachmentFailure.tooLarge) {
            try await NativeAttachmentImage.file(tooLarge, using: files)
        }
    }

    @Test func fileThatIsNotAnImageOrHasNoSizeIsUnsupported() async throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let text = root.appending(path: "notes.txt")
        try Data("Coffee 4.50".utf8).write(to: text)
        await #expect(throws: NativeAttachmentFailure.unsupported) {
            try await NativeAttachmentImage.file(text, using: files)
        }
        let directory = root.appending(path: "photos.png")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        await #expect(throws: NativeAttachmentFailure.unsupported) {
            try await NativeAttachmentImage.file(directory, using: files)
        }
    }

    @Test func missingFileReportsTheReadError() async throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        await #expect(throws: CocoaError.self) {
            try await NativeAttachmentImage.file(root.appending(path: "missing.pdf"), using: files)
        }
    }

    @Test func thumbnailFitsTheLongSideAndRefusesOtherData() async throws {
        let preview = try #require(await NativeAttachmentImage.thumbnail(try png(width: 400, height: 200), pixels: 100))
        #expect(preview.width == 100)
        #expect(preview.height == 50)
        #expect(await NativeAttachmentImage.thumbnail(Data("not an image".utf8), pixels: 100) == nil)
        #expect(await NativeAttachmentImage.thumbnail(Data(), pixels: 100) == nil)
    }

    @Test func emptyDataAndUnreadablePhotoGiveNoJPEG() async throws {
        #expect(NativeAttachmentImage.jpeg(Data()) == nil)
        #expect(await NativeAttachmentImage.photo(Data("not an image".utf8)) == nil)
        let photo = try #require(NativeAttachmentImage.prepared(try png(width: 80, height: 40), type: .png))
        #expect(photo.1 == "image/jpeg")
        #expect(try pixels(photo.0).type == UTType.jpeg.identifier)
    }
}
