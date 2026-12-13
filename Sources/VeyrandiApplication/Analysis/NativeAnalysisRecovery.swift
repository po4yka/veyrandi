public enum NativeAnalysisRecovery: Hashable, Sendable {
    case tryAgain
    case reviewAgain
    case chooseRoute, replaceKey
    case changeContext
    case checkAgain
}

extension NativeAnalysisFailure {
    public func recovery(attempt: Int) -> NativeAnalysisRecovery? {
        switch self {
        case .rateLimited: attempt < 2 ? .tryAgain : .chooseRoute
        case .planLimitReached, .planUsageUnavailable, .creditExhausted, .modelUnavailable, .cloudNotConfigured,
            .analysisOff, .ineligible, .overLimit,
            .limitUnchecked:
            .chooseRoute
        case .keyRejected: .replaceKey
        case .timedOut, .offline, .providerFailed, .routeChanged, .answeredByAnotherModel, .staleReview,
            .missingExchangeRate,
            .invalidConsent, .invalidOutput, .generationFailed, .unverifiedAmount:
            .reviewAgain
        case .refused, .guardrail, .capacityExceeded, .invalidScope, .mixedCurrencies, .threadChanged: .changeContext
        case .disabled, .resourcesNotReady, .unknownUnavailable, .modelListOutdated: .checkAgain
        case .unsupportedLanguage, .cancelled, .accessChanged, .alreadyInProgress, .unknownOutcome: nil
        }
    }

    public var statesRoutePromise: Bool {
        switch self {
        case .rateLimited, .creditExhausted, .timedOut, .offline, .modelUnavailable, .cloudNotConfigured,
            .providerFailed, .modelListOutdated, .planLimitReached, .planUsageUnavailable:
            true
        default: false
        }
    }

    public var isDeviceState: Bool {
        [.ineligible, .disabled, .resourcesNotReady, .unsupportedLanguage, .unknownUnavailable].contains(self)
    }
}
