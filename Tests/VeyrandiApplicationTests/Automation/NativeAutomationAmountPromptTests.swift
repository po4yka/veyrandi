import Testing
import VeyrandiApplication

/// A Shortcuts run can fill a required amount with a default in the device currency. A wrong amount or currency
/// asks for the amount again; the other failures end the action with a dialog.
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
