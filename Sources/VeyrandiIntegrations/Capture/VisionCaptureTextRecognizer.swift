#if os(iOS) || os(macOS)
    public import Foundation
    import ImageIO
    import PDFKit
    import UniformTypeIdentifiers
    public import VeyrandiApplication
    import Vision

    public struct VisionCaptureTextRecognizer: NativeCaptureTextRecognizer {
        public static let fileLimit = 10 * 1024 * 1024

        public init() {}

        public func recognize(imageData: Data, crop: NativeCaptureCrop) async throws -> NativeCaptureDocumentText {
            try await Self.recognizeImage(imageData, crop: crop)
        }

        public func read(fileAt url: URL) async throws -> NativeCaptureDocumentText {
            try await Self.readFile(url)
        }

        @concurrent
        private static func recognizeImage(
            _ imageData: Data, crop: NativeCaptureCrop
        ) async throws -> NativeCaptureDocumentText {
            guard let image = Self.downscaled(imageData) else { throw NativeCaptureFailure.unreadable }
            let text = try await Self.text(in: Self.cropped(image, crop))
            guard !text.isEmpty else { throw NativeCaptureFailure.unreadable }
            return .init(text: text, pageCount: 1)
        }

        @concurrent
        private static func readFile(_ url: URL) async throws -> NativeCaptureDocumentText {
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
            guard size <= Self.fileLimit else { throw NativeCaptureFailure.tooLarge }
            guard let type = UTType(filenameExtension: url.pathExtension) else {
                throw NativeCaptureFailure.unsupported
            }
            if type.conforms(to: .pdf) { return try await readPDF(url) }
            if type.conforms(to: .image) { return try await recognizeImage(Data(contentsOf: url), crop: .full) }
            if type.conforms(to: .plainText) {
                let text: String
                do {
                    text = try String(contentsOf: url, encoding: .utf8)
                } catch {
                    throw NativeCaptureFailure.unreadable
                }
                guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                    throw NativeCaptureFailure.unreadable
                }
                guard text.count <= NativeCaptureInput.documentLimit else { throw NativeCaptureFailure.tooLong }
                return .init(text: text, pageCount: 1)
            }
            throw NativeCaptureFailure.unsupported
        }

        private static func readPDF(_ url: URL) async throws -> NativeCaptureDocumentText {
            guard let document = PDFDocument(url: url) else { throw NativeCaptureFailure.unreadable }
            guard !document.isLocked else { throw NativeCaptureFailure.locked }
            guard document.pageCount <= NativeCaptureInput.maximumDocumentPages else {
                throw NativeCaptureFailure.tooManyPages
            }
            var pages: [String] = []
            for index in 0..<document.pageCount {
                try Task.checkCancellation()
                let (text, image) = autoreleasepool { () -> (String?, CGImage?) in
                    guard let page = document.page(at: index) else { return (nil, nil) }
                    if let text = page.string, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        return (text, nil)
                    }
                    return (nil, page.pageRef.flatMap { rasterize($0) })
                }
                if let text {
                    pages.append(text)
                } else if let image {
                    pages.append(try await Self.text(in: image))
                }
            }
            let text = pages.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { throw NativeCaptureFailure.unreadable }
            guard text.count <= NativeCaptureInput.documentLimit else { throw NativeCaptureFailure.tooLong }
            return .init(text: text, pageCount: document.pageCount)
        }

        private static func rasterize(_ page: CGPDFPage) -> CGImage? {
            let width = 1_600
            let height = 2_200
            guard
                let context = CGContext(
                    data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
            else { return nil }
            let frame = CGRect(x: 0, y: 0, width: width, height: height)
            context.setFillColor(gray: 1, alpha: 1)
            context.fill(frame)
            context.concatenate(page.getDrawingTransform(.mediaBox, rect: frame, rotate: 0, preserveAspectRatio: true))
            context.drawPDFPage(page)
            return context.makeImage()
        }

        @concurrent
        private static func text(in image: CGImage) async throws -> String {
            var request = RecognizeDocumentsRequest()
            request.textRecognitionOptions.recognitionLanguages = [
                Locale.Language(identifier: "en-US"), Locale.Language(identifier: "ru-RU"),
            ]
            request.textRecognitionOptions.useLanguageCorrection = true
            request.barcodeDetectionOptions.enabled = false
            guard let document = try await request.perform(on: image, orientation: nil).first?.document else {
                return ""
            }
            let lines = document.text.lines.map { (text: $0.transcript, box: $0.boundingBox.cgRect) }
            var rows: [(midY: CGFloat, height: CGFloat, parts: [(x: CGFloat, text: String)])] = []
            for line in lines.sorted(by: { $0.box.midY > $1.box.midY }) {
                if let index = rows.lastIndex(where: {
                    abs($0.midY - line.box.midY) < max($0.height, line.box.height) / 2
                }) {
                    rows[index].parts.append((line.box.minX, line.text))
                } else {
                    rows.append((line.box.midY, line.box.height, [(line.box.minX, line.text)]))
                }
            }
            return rows.map { row in row.parts.sorted { $0.x < $1.x }.map(\.text).joined(separator: " ") }
                .joined(separator: "\n")
        }

        private static func downscaled(_ data: Data, maxPixelSize: Int = 3_000) -> CGImage? {
            guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
                kCGImageSourceShouldCacheImmediately: true,
            ]
            return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        }

        private static func cropped(_ image: CGImage, _ crop: NativeCaptureCrop) -> CGImage {
            let width = CGFloat(image.width), height = CGFloat(image.height)
            let rect = CGRect(
                x: crop.left * width, y: crop.top * height, width: crop.width * width, height: crop.height * height
            ).integral
            return image.cropping(to: rect) ?? image
        }
    }
#endif
