import Foundation
import Testing
import VeyrandiApplication

struct NativeAICostTests {
    @Test func estimateCountsEveryInputTokenAndTheFullOutputLimit() throws {
        let pricing = try #require(
            NativeAIPricing(prompt: "0.000001", completion: "0.000005", listedAt: Date(timeIntervalSince1970: 0)))
        let value = NativeAICostEstimate.maximum(inputBytes: 300, maxOutputTokens: 1_000, pricing: pricing)
        #expect(value == Decimal(string: "0.0063", locale: Locale(identifier: "en_US_POSIX")))
    }

    @Test func estimateRoundsUpAtTheFourthDecimal() throws {
        let pricing = try #require(
            NativeAIPricing(prompt: "0.0000001", completion: "0", listedAt: Date(timeIntervalSince1970: 0)))
        let value = NativeAICostEstimate.maximum(inputBytes: 1, maxOutputTokens: 0, pricing: pricing)
        #expect(value == Decimal(string: "0.0002", locale: Locale(identifier: "en_US_POSIX")))
    }

    @Test func cyrillicTextCountsEveryByte() throws {
        let instant = Date(timeIntervalSince1970: 0)
        let pricing = try #require(NativeAIPricing(prompt: "1", completion: "0", listedAt: instant))
        let value = NativeAICostEstimate.maximum(inputBytes: "кофе".utf8.count, maxOutputTokens: 0, pricing: pricing)
        #expect(value == 1_008)
    }

    @Test func noReportedFieldGivesNoUsage() {
        #expect(NativeAIUsage.reported(inputTokens: nil, outputTokens: nil) == nil)
        #expect(NativeAIUsage.reported(inputTokens: 3, outputTokens: nil)?.inputTokens == 3)
    }

    @Test func missingOrInvalidPricesGiveNoPricing() {
        let instant = Date(timeIntervalSince1970: 0)
        #expect(NativeAIPricing(prompt: nil, completion: "0.1", listedAt: instant) == nil)
        #expect(NativeAIPricing(prompt: "abc", completion: "0.1", listedAt: instant) == nil)
        #expect(NativeAIPricing(prompt: "-0.1", completion: "0.1", listedAt: instant) == nil)
        #expect(NativeAIPricing(prompt: "0.1", completion: nil, listedAt: instant) == nil)
    }
}
