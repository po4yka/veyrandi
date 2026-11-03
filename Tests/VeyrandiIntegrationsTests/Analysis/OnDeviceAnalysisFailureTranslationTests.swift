import Foundation
import FoundationModels
import Testing
import VeyrandiApplication

@testable import VeyrandiIntegrations

/// The on-device model reports its own errors; the analysis history keeps only the app failure that each one maps to.
struct OnDeviceAnalysisFailureTranslationTests {
    private enum UnknownModelError: Error { case lost }

    @Test func cancellationAndAppFailuresKeepTheirMeaning() {
        #expect(FoundationModelsAnalysisModel.failure(CancellationError()) == .cancelled)
        #expect(FoundationModelsAnalysisModel.failure(NativeAnalysisFailure.capacityExceeded) == .capacityExceeded)
        #expect(FoundationModelsAnalysisModel.failure(NativeAnalysisFailure.invalidOutput) == .invalidOutput)
        #expect(FoundationModelsAnalysisModel.failure(NativeAnalysisFailure.resourcesNotReady) == .resourcesNotReady)
    }

    @available(iOS 27.0, macOS 27.0, visionOS 27.0, *)
    @Test func modelErrorsMapToTheFailureThatThePersonSees() {
        let cases: [(LanguageModelError, NativeAnalysisFailure)] = [
            (
                .contextSizeExceeded(.init(contextSize: 4096, tokenCount: 5000, debugDescription: "synthetic")),
                .capacityExceeded
            ),
            (.guardrailViolation(.init(debugDescription: "synthetic")), .guardrail),
            (.refusal(.init(explanation: "synthetic", debugDescription: "synthetic")), .refused),
            (
                .unsupportedLanguageOrLocale(.init(languageCode: .init("xx"), debugDescription: "synthetic")),
                .unsupportedLanguage
            ),
            (.timeout(.init(debugDescription: "synthetic")), .generationFailed),
            (.rateLimited(.init(resetDate: nil, debugDescription: "synthetic")), .generationFailed),
        ]
        for (error, expected) in cases {
            #expect(FoundationModelsAnalysisModel.failure(error) == expected)
        }
    }

    @available(iOS 27.0, macOS 27.0, visionOS 27.0, *)
    @Test func anyOtherErrorIsAGenerationFailure() {
        #expect(FoundationModelsAnalysisModel.failure(UnknownModelError.lost) == .generationFailed)
        #expect(FoundationModelsAnalysisModel.failure(URLError(.timedOut)) == .generationFailed)
    }
}
