public import VeyrandiCore

/// What the "Check a purchase" action shows outside the check sheet (F-267): a read-only preview of a check and the
/// decisions that the sheet offers. Making it writes nothing, so showing it again writes nothing.
public enum NativePurchaseSnippet: Hashable, Sendable {
    /// A decision of the check. Each one writes only after the person confirms it in the app.
    public enum Action: Hashable, Sendable {
        case buyNow
        case wait(days: Int)
        case skip
    }

    /// Amounts are hidden, or the open book could not give a check: generic text and no figure.
    case generic
    /// The budget and the daily allowance after the price, and Buy now, Wait, and Skip in that order. Wait is
    /// offered only when the price has a wait of one day or more.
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

    /// The price or the payment that a system action passed in, or nil when it states no positive amount in a known
    /// currency. The action then asks for the price, or says that the amount is not available; it never assumes one,
    /// and an amount is never zero.
    public static func amount(_ amount: String?, currency: String?) -> Money? {
        guard let amount, let currency, let code = try? Currency(code: currency),
            let money = try? Money(amount, currency: code), money.isPositive
        else { return nil }
        return money
    }
}
