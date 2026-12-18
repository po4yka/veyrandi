import Testing
import VeyrandiApplication
@testable import VeyrandiUI

struct NativeAnalysisFailureTextTests {
    @Test(arguments: [
        NativeAnalysisFailure.generationFailed, .invalidOutput, .unverifiedAmount, .invalidScope, .accessChanged,
        .staleReview, .invalidConsent, .alreadyInProgress, .unknownOutcome, .threadChanged,
    ])
    func modelFailureGivesItsCauseAndNoBlame(_ reason: NativeAnalysisFailure) {
        let text = NativeAnalysisFailureText.key(.request(reason))
        #expect(!text.contains("sent"), "An on-device question is not sent anywhere.")
        #expect(!text.contains("Check the accounts and access"))
        #expect(!text.isEmpty)
    }

    @Test func eachModelFailureHasItsOwnText() {
        let texts = [NativeAnalysisFailure.generationFailed, .invalidOutput, .unverifiedAmount].map {
            NativeAnalysisFailureText.key(.request($0))
        }
        #expect(Set(texts).count == texts.count)
        #expect(texts[0] == "The model could not answer this question. Try again, or ask in other words.")
    }

    @Test func sessionFailuresKeepTheirOwnText() {
        #expect(NativeAnalysisFailureText.key(.historyUnavailable) == "History could not be opened. Try again.")
        #expect(NativeAnalysisFailureText.key(.sourceUnavailable) == "Your records could not be opened. Try again.")
        #expect(NativeAnalysisFailureText.key(nil) == "Choose the accounts for this question, then try again.")
    }
}
