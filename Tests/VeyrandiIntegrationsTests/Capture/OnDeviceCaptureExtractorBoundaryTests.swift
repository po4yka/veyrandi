import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations

/// The paths of the on-device route that end before a model is asked. They give the same result on every host.
struct OnDeviceCaptureExtractorBoundaryTests {
    private func input(_ text: String) throws -> NativeCaptureInput {
        try NativeCaptureInput(
            source: .text, text: text, today: FinancialDate(year: 2026, month: 10, day: 13), localeIdentifier: "en_US",
            categoryNames: ["Groceries"])
    }

    @Test func textWithoutAmountsReturnsTheParserResultWithoutAModel() async throws {
        let result = try await FoundationModelsCaptureExtractor().extract(try input("the parking thing"))
        #expect(result.items.isEmpty)
        #expect(result.notUnderstood == ["the parking thing"])
        #expect(result.usage == nil)
    }

    @Test func cancelledCaptureReturnsNoResult() async throws {
        let extractor = FoundationModelsCaptureExtractor()
        let value = try input("coffee 4.50")
        let outcome = await Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await extractor.extract(value)
        }.result
        #expect(throws: CancellationError.self) { try outcome.get() }
    }
}


#if os(iOS)
    import Foundation
    import UIKit

    struct CaptureDocumentBoundaryTests {
        @MainActor
        @Test func aPDFBeyondThePageLimitIsRejectedBeforeRecognition() async throws {
            let bounds = CGRect(x: 0, y: 0, width: 200, height: 200)
            let renderer = UIGraphicsPDFRenderer(bounds: bounds)
            let url = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).pdf")
            defer { try? FileManager.default.removeItem(at: url) }
            try renderer.writePDF(to: url) { context in
                for _ in 0...NativeCaptureInput.maximumDocumentPages { context.beginPage() }
            }
            await #expect(throws: NativeCaptureFailure.tooManyPages) {
                try await VisionCaptureTextRecognizer().read(fileAt: url)
            }
        }

        @Test func anOverlongTextFileDoesNotReturnAPartialAmount() async throws {
            let url = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).txt")
            defer { try? FileManager.default.removeItem(at: url) }
            let text = String(repeating: "x", count: NativeCaptureInput.documentLimit - 4) + " $123.45"
            try Data(text.utf8).write(to: url)
            await #expect(throws: NativeCaptureFailure.tooLong) {
                try await VisionCaptureTextRecognizer().read(fileAt: url)
            }
        }
    }
#endif
