import Testing
import VeyrandiApplication

struct NativeAnalysisFailureActionTests {
    @Test(arguments: [
        (NativeAnalysisFailure.creditExhausted, NativeAnalysisRecovery.chooseRoute),
        (.modelUnavailable, .chooseRoute), (.cloudNotConfigured, .chooseRoute), (.analysisOff, .chooseRoute),
        (.ineligible, .chooseRoute), (.keyRejected, .replaceKey), (.timedOut, .reviewAgain), (.offline, .reviewAgain),
        (.providerFailed, .reviewAgain), (.routeChanged, .reviewAgain), (.staleReview, .reviewAgain),
        (.refused, .changeContext), (.guardrail, .changeContext), (.capacityExceeded, .changeContext),
        (.disabled, .checkAgain), (.resourcesNotReady, .checkAgain), (.unknownUnavailable, .checkAgain),
        (.modelListOutdated, .checkAgain),
    ])
    func failureOffersItsAction(_ failure: NativeAnalysisFailure, _ recovery: NativeAnalysisRecovery) {
        #expect(failure.recovery(attempt: 1) == recovery)
    }

    @Test func rateLimitAllowsOneVisibleRetryAndThenARouteChoice() {
        #expect(NativeAnalysisFailure.rateLimited.recovery(attempt: 1) == .tryAgain)
        #expect(NativeAnalysisFailure.rateLimited.recovery(attempt: 2) == .chooseRoute)
    }

    @Test(arguments: [NativeAnalysisFailure.cancelled, .unsupportedLanguage, .accessChanged, .unknownOutcome])
    func stoppedUnsupportedAndWithheldStatesOfferNoRetry(_ failure: NativeAnalysisFailure) {
        #expect(failure.recovery(attempt: 1) == nil)
    }

    @Test(arguments: [
        NativeAnalysisFailure.rateLimited, .creditExhausted, .timedOut, .offline, .modelUnavailable,
        .cloudNotConfigured, .providerFailed, .modelListOutdated,
    ])
    func retryOrRouteFailureStatesThePromise(_ failure: NativeAnalysisFailure) {
        #expect(failure.statesRoutePromise)
    }

    @Test(arguments: [
        NativeAnalysisFailure.keyRejected, .routeChanged, .refused, .cancelled, .disabled, .unsupportedLanguage,
        .analysisOff,
    ])
    func otherFailureDoesNotStateThePromise(_ failure: NativeAnalysisFailure) {
        #expect(!failure.statesRoutePromise)
    }

    @Test func aFailureAfterTheRequestLeftMayStillCharge() {
        for failure: NativeAnalysisFailure in [.timedOut, .providerFailed, .invalidOutput, .answeredByAnotherModel] {
            #expect(failure.mayHaveCharge)
        }
        // A route change found before the send, a refused limit and no connection sent nothing.
        for failure: NativeAnalysisFailure in [.routeChanged, .overLimit, .limitUnchecked, .offline, .keyRejected] {
            #expect(!failure.mayHaveCharge)
        }
        #expect(NativeAnalysisFailure.answeredByAnotherModel.recovery(attempt: 1) == .reviewAgain)
    }

    @Test func onlyAForwardingProviderHasAnUpstreamAuthor() {
        #expect(NativeAIProvider.openRouter.upstreamAuthor(model: "anthropic/claude-fable-5-1") == "anthropic")
        #expect(NativeAIProvider.openAI.upstreamAuthor(model: "gpt-6.1-terra") == nil)
        #expect(NativeAIProvider.anthropic.upstreamAuthor(model: "claude-haiku-5-5") == nil)
        #expect(NativeAIProvider.openRouter.recipients(model: "anthropic/x") == ["openrouter", "upstream:anthropic"])
    }
}
