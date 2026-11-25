import Testing
import VeyrandiApplication

struct NativeAutomationAmountPromptTests {
    @Test(arguments: [
        NativeAutomationEntryFailure.invalidAmount, .unsupportedCurrency, .currencyMismatch,
    ])
    func anAmountFailureAsksForTheAmountAgain(_ failure: NativeAutomationEntryFailure) {
        #expect(failure.asksForAmount)
    }

    @Test(arguments: [
        NativeAutomationEntryFailure.bookChanged, .missingAccount, .sameAccount, .missingCategory,
    ])
    func anotherFailureEndsTheAction(_ failure: NativeAutomationEntryFailure) {
        #expect(!failure.asksForAmount)
    }
}
