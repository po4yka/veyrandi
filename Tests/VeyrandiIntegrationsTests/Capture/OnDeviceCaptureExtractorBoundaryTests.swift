import Foundation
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
