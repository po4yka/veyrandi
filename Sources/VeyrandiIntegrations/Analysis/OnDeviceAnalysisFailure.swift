import FoundationModels
import VeyrandiApplication

extension FoundationModelsAnalysisModel {
    static func failure(_ error: any Error) -> NativeAnalysisFailure {
        if error is CancellationError { return .cancelled }
        if let error = error as? NativeAnalysisFailure { return error }
        if #available(iOS 27.0, macOS 27.0, visionOS 27.0, *) {
            if let modelError = error as? SystemLanguageModel.Error,
                case .assetsUnavailable = modelError
            {
                return .resourcesNotReady
            }
            guard let error = error as? LanguageModelError else { return .generationFailed }
            return currentFailure(error)
        } else {
            #if os(iOS)
                return .generationFailed
            #else
                return platform26Failure(error)
            #endif
        }
    }

    @available(iOS, unavailable)
    @available(macOS, introduced: 26.0, obsoleted: 27.0)
    @available(visionOS, introduced: 26.0, obsoleted: 27.0)
    private static func platform26Failure(_ error: any Error) -> NativeAnalysisFailure {
        guard let error = error as? LanguageModelSession.GenerationError else { return .generationFailed }
        switch error {
        case .exceededContextWindowSize: return .capacityExceeded
        case .guardrailViolation: return .guardrail
        case .refusal: return .refused
        case .unsupportedLanguageOrLocale: return .unsupportedLanguage
        case .assetsUnavailable: return .resourcesNotReady
        default: return .generationFailed
        }
    }

    @available(iOS 27.0, macOS 27.0, visionOS 27.0, *)
    private static func currentFailure(_ error: LanguageModelError) -> NativeAnalysisFailure {
        switch error {
        case .contextSizeExceeded: .capacityExceeded
        case .guardrailViolation: .guardrail
        case .refusal: .refused
        case .unsupportedLanguageOrLocale: .unsupportedLanguage
        case .timeout: .timedOut
        default: .generationFailed
        }
    }
}
