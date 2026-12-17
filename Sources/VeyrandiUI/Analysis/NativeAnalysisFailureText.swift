import VeyrandiApplication

enum NativeAnalysisFailureText {
    static func key(_ failure: NativeAnalysisSessionFailure?) -> String {
        switch failure {
        case .historyUnavailable: "History could not be opened. Try again."
        case .sourceUnavailable: "Your records could not be opened. Try again."
        case .request(let reason): key(reason)
        case nil: "Choose the accounts for this question, then try again."
        }
    }

    static func key(_ reason: NativeAnalysisFailure) -> String {
        switch reason {
        case .generationFailed: "The model could not answer this question. Try again, or ask in other words."
        case .invalidOutput: "The answer did not match your records, so it is not shown. Try again."
        case .unverifiedAmount: "The answer had an amount that is not in your records, so it is not shown. Try again."
        case .invalidScope: "This question does not fit the chosen accounts and period. Change them and try again."
        case .accessChanged: "Access to this book changed. Check again."
        case .staleReview, .invalidConsent: "Your records changed after the review. Review the question again."
        case .alreadyInProgress: "A question is already in progress. Wait for its answer."
        case .unknownOutcome: "The result of the last question is not known. Open Analysis runs to see it."
        default: "The question could not be answered. Try again."
        }
    }
}
