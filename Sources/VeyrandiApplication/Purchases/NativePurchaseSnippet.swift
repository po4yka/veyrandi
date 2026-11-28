public import VeyrandiCore

public enum NativePurchaseSnippet: Hashable, Sendable {
    public enum Action: Hashable, Sendable {
        case buyNow
        case wait(days: Int)
        case skip
    }

    case generic
    case preview(
        envelope: NativeCheckLine<NativeEnvelopeAfter>, allowance: NativeCheckLine<NativeAllowanceAfter>,
        actions: [Action])

    public init(_ check: NativePurchaseCheck?, amountsHidden: Bool) {
        guard let check, !amountsHidden else {
            self = .generic
            return
        }
        var actions: [Action] = [.buyNow]
        if case .value(let days) = check.waitDays, days > 0 { actions.append(.wait(days: days)) }
        actions.append(.skip)
        self = .preview(envelope: check.envelope, allowance: check.allowance, actions: actions)
    }

    public static func amount(_ amount: String?, currency: String?) -> Money? {
        guard let amount, let currency, let code = Currency(isoCode: currency),
            let money = Money(exactly: amount, currency: code), money.isPositive
        else { return nil }
        return money
    }
}
