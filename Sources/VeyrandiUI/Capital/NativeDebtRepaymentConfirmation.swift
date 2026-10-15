/// Hidden repayment controls use one policy before control visibility and save dispatch.
public enum NativeDebtRepaymentConfirmation: Equatable, Sendable {
    case none
    case overpaymentCredit
    case reviewedRepayment

    public static func required(hidden: Bool, requiresCredit: Bool) -> Self {
        hidden ? .reviewedRepayment : requiresCredit ? .overpaymentCredit : .none
    }
    public static func permitsSave(hidden: Bool, requiresCredit: Bool, affirmed: Bool) -> Bool {
        required(hidden: hidden, requiresCredit: requiresCredit) == .none || affirmed
    }
}
