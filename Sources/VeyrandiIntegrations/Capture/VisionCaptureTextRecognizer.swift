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
            request.textRecognitionOptions.recognitionLanguages = languages(
                preferred: Locale.preferredLanguages, supported: request.supportedRecognitionLanguages)
            request.textRecognitionOptions.useLanguageCorrection = true
            request.barcodeDetectionOptions.enabled = false
            guard let document = try await request.perform(on: image, orientation: nil).first?.document else {
                return ""
            }
            let lines = document.text.lines
            let widest = lines.sorted { $0.topRight.x - $0.topLeft.x > $1.topRight.x - $1.topLeft.x }.prefix(3)
            let slopes = widest.compactMap { line -> CGFloat? in
                let width = line.topRight.x - line.topLeft.x
                let slope = width > 0 ? (line.topRight.y - line.topLeft.y) / width : 0
                return abs(slope) < 0.15 ? slope : nil
            }
            let readings = ([0] + slopes).map { rows(lines, slope: $0) }
            return (readings.min { $0.count < $1.count } ?? []).joined(separator: "\n")
        }

        static func languages(preferred: [String], supported: [Locale.Language]) -> [Locale.Language] {
            (preferred + ["en-US", "ru-RU"]).reduce(into: []) { result, identifier in
                let wanted = Locale.Language(identifier: identifier)
                let match = supported.first {
                    $0.languageCode == wanted.languageCode && $0.script == wanted.script
                }
                if let match, !result.contains(match) { result.append(match) }
            }
        }

        private static func rows(_ lines: [RecognizedTextObservation], slope: CGFloat) -> [String] {
            let level = lines.map { line in
                (
                    text: line.transcript, x: line.topLeft.x,
                    midY: (line.topLeft.y + line.bottomLeft.y) / 2 - slope * line.topLeft.x,
                    height: abs(line.topLeft.y - line.bottomLeft.y)
                )
            }
            var rows: [(midY: CGFloat, height: CGFloat, parts: [(x: CGFloat, text: String)])] = []
            for line in level.sorted(by: { $0.midY > $1.midY }) {
                if let index = rows.lastIndex(where: {
                    abs($0.midY - line.midY) < max($0.height, line.height) / 2
                }) {
                    rows[index].parts.append((line.x, line.text))
                } else {
                    rows.append((line.midY, line.height, [(line.x, line.text)]))
                }
            }
            return rows.map { row in row.parts.sorted { $0.x < $1.x }.map(\.text).joined(separator: " ") }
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
