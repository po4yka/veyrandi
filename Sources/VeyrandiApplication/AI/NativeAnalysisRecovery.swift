/// What a person can do after an Ask AI failure. No action moves a request to another route.
public enum NativeAnalysisRecovery: Hashable, Sendable {
    /// A new run on the same route and approval. The provider can charge for it.
    case tryAgain
    /// Opens the review again, because the earlier request may have been charged.
    case reviewAgain
    /// Opens Settings > AI analysis.
    case chooseRoute, replaceKey
    /// Returns to the account context, because the model declined this context.
    case changeContext
    /// Reads the model state again. Only a state that can change offers it.
    case checkAgain
}

extension NativeAnalysisFailure {
    /// The one action of this failure on the given attempt, or nil when no action can help.
    public func recovery(attempt: Int) -> NativeAnalysisRecovery? {
        switch self {
        case .rateLimited: attempt < 2 ? .tryAgain : .chooseRoute
        case .creditExhausted, .modelUnavailable, .cloudNotConfigured, .analysisOff, .ineligible, .overLimit,
            .limitUnchecked:
            .chooseRoute
        case .keyRejected: .replaceKey
        case .timedOut, .offline, .providerFailed, .routeChanged, .answeredByAnotherModel, .staleReview,
            .invalidConsent, .invalidOutput, .generationFailed, .unverifiedAmount:
            .reviewAgain
        case .refused, .guardrail, .capacityExceeded, .invalidScope, .mixedCurrencies, .threadChanged: .changeContext
        case .disabled, .resourcesNotReady, .unknownUnavailable, .modelListOutdated: .checkAgain
        case .unsupportedLanguage, .cancelled, .accessChanged, .alreadyInProgress, .unknownOutcome: nil
        }
    }

    /// A cloud failure whose action is a retry or a route choice says that Veyrandi did not switch routes. A rejected
    /// key opens AI settings, which state the long promise, so its surface does not repeat it.
    public var statesRoutePromise: Bool {
        switch self {
        case .rateLimited, .creditExhausted, .timedOut, .offline, .modelUnavailable, .cloudNotConfigured,
            .providerFailed, .modelListOutdated:
            true
        default: false
        }
    }

    /// A state of the on-device model. A cloud route or the off route never reports it.
    public var isDeviceState: Bool {
        [.ineligible, .disabled, .resourcesNotReady, .unsupportedLanguage, .unknownUnavailable].contains(self)
    }
}
