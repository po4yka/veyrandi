import Testing
import VeyrandiUI

struct NativeDebtRepaymentPrivacyTests {
    @Test(arguments: [false, true])
    func hiddenControlAndEligibilityAreUniform(requiresCredit: Bool) {
        #expect(
            NativeDebtRepaymentConfirmation.required(hidden: true, requiresCredit: requiresCredit) == .reviewedRepayment
        )
        #expect(
            !NativeDebtRepaymentConfirmation.permitsSave(hidden: true, requiresCredit: requiresCredit, affirmed: false))
        #expect(
            NativeDebtRepaymentConfirmation.permitsSave(hidden: true, requiresCredit: requiresCredit, affirmed: true))
    }
    @Test func visibleModeKeepsExplicitCreditConfirmation() {
        #expect(NativeDebtRepaymentConfirmation.required(hidden: false, requiresCredit: false) == .none)
        #expect(NativeDebtRepaymentConfirmation.required(hidden: false, requiresCredit: true) == .overpaymentCredit)
        #expect(NativeDebtRepaymentConfirmation.permitsSave(hidden: false, requiresCredit: false, affirmed: false))
        #expect(!NativeDebtRepaymentConfirmation.permitsSave(hidden: false, requiresCredit: true, affirmed: false))
        #expect(NativeDebtRepaymentConfirmation.permitsSave(hidden: false, requiresCredit: true, affirmed: true))
    }
}
