import Testing
import VeyrandiApplication
import VeyrandiCore

private struct MinimalAnalysisModel: NativeAnalysisModel {
    func readiness(language: AppLanguage) async -> NativeAnalysisReadiness { .unavailable(.disabled) }

    func converse(_ input: NativeConversationInput) async throws -> NativeAnalysisSelection {
        throw NativeAnalysisFailure.disabled
    }
}

@Suite("Analysis model defaults")
struct NativeAnalysisModelDefaultsTests {
    @Test("A model without prices knows no price for any provider", arguments: NativeAIProvider.allCases)
    func noPrice(provider: NativeAIProvider) async {
        #expect(await MinimalAnalysisModel().pricing(model: "synthetic.model", provider: provider) == nil)
    }

    @Test("A model without settings reviews every cloud request")
    func reviewsEveryRequest() async {
        #expect(await MinimalAnalysisModel().reviewsBeforeSending())
    }
}
