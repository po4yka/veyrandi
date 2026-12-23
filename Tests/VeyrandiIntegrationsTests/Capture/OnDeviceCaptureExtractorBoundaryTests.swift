import CoreGraphics
import CoreText
import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiIntegrations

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

struct CaptureDocumentBoundaryTests {
    private func pdf(_ pages: [String]) throws -> Data {
        let bytes = NSMutableData()
        var bounds = CGRect(x: 0, y: 0, width: 300, height: 200)
        let consumer = try #require(CGDataConsumer(data: bytes))
        let context = try #require(CGContext(consumer: consumer, mediaBox: &bounds, nil))
        let font = CTFontCreateWithName("Helvetica" as CFString, 14, nil)
        for text in pages {
            context.beginPDFPage(nil)
            let line = NSAttributedString(
                string: text, attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font])
            context.textPosition = CGPoint(x: 20, y: 100)
            CTLineDraw(CTLineCreateWithAttributedString(line), context)
            context.endPDFPage()
        }
        context.closePDF()
        return bytes as Data
    }

    private func read(_ data: Data, as suffix: String) async throws -> NativeCaptureDocumentText {
        let url = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).\(suffix)")
        defer { try? FileManager.default.removeItem(at: url) }
        try data.write(to: url)
        return try await VisionCaptureTextRecognizer().read(fileAt: url)
    }

    @Test(arguments: [
        (["ar-EG", "en-GE"], ["ar-SA", "en-US", "ru-RU"]), (["ka-GE", "ru-GE"], ["ru-RU", "en-US"]),
        (["zh-Hant-HK"], ["zh-Hant", "en-US", "ru-RU"]),
    ])
    func recognitionStartsWithThePreferredLanguages(preferred: [String], expected: [String]) {
        let supported = ["en-US", "zh-Hans", "zh-Hant", "ru-RU", "ar-SA"].map(Locale.Language.init(identifier:))
        let chosen = VisionCaptureTextRecognizer.languages(preferred: preferred, supported: supported)
        #expect(chosen == expected.map(Locale.Language.init(identifier:)))
    }

    @Test func aPDFBeyondThePageLimitIsRejectedBeforeRecognition() async throws {
        let data = try pdf([String](repeating: "", count: NativeCaptureInput.maximumDocumentPages + 1))
        await #expect(throws: NativeCaptureFailure.tooManyPages) { try await read(data, as: "pdf") }
    }

    @Test func selectableTextRetainsPageOrderAndAmounts() async throws {
        let data = try pdf(["Coffee 4.25", "Taxi 13.00"])
        let scanned = try await read(data, as: "pdf")
        #expect(scanned.pageCount == 2)
        #expect(scanned.text.split(separator: "\n") == ["Coffee 4.25", "Taxi 13.00"])
    }

    @Test func anOverlongTextFileDoesNotReturnAPartialAmount() async throws {
        let text = String(repeating: "x", count: NativeCaptureInput.documentLimit - 4) + " $123.45"
        await #expect(throws: NativeCaptureFailure.tooLong) { try await read(Data(text.utf8), as: "txt") }
    }

    @Test func plainTextKeepsItsContentsAndRejectsUnreadableInputs() async throws {
        let text = "Coffee 4.25\nTaxi 13.00"
        let file = try await read(Data(text.utf8), as: "txt")
        #expect(file == NativeCaptureDocumentText(text: text, pageCount: 1))
        for data in [Data([0xff, 0xff]), Data("  \n".utf8)] {
            await #expect(throws: NativeCaptureFailure.unreadable) { try await read(data, as: "txt") }
        }
        let invalid = Data(text.utf8)
        await #expect(throws: NativeCaptureFailure.unreadable) { try await read(invalid, as: "png") }
        await #expect(throws: NativeCaptureFailure.unsupported) { try await read(invalid, as: "zip") }
        await #expect(throws: NativeCaptureFailure.tooLarge) {
            try await read(Data(count: VisionCaptureTextRecognizer.fileLimit + 1), as: "txt")
        }
    }
}
