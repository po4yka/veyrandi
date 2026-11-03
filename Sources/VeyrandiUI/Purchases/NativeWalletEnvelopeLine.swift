#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// "{left} left in {envelope}" after a Wallet draft (F-268). The envelope comes from the category of the
    /// latest expense at the merchant. It is a preview: the budget changes only when the draft is confirmed.
    struct NativeWalletEnvelopeLine: View {
        let capture: NativeWalletCapture
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate

        var body: some View {
            if !hidden, let line {
                Group {
                    if line.after.isNegative, let over = try? line.after.negated() {
                        Text.shell("Over \(line.envelope.name) by \(text.money(over)) if confirmed")
                    } else {
                        Text.shell("\(text.money(line.after)) left in \(line.envelope.name) if confirmed")
                    }
                }
                .font(.footnote).foregroundStyle(.secondary)
            }
        }

        private var text: NativePurchaseText { .init(locale: locale, hidden: hidden) }

        private var line: (envelope: NativeEnvelope, after: Money)? {
            guard let read = ledger.financialRead, let today = NativeFinancialDay.current(referenceDate),
                let category = NativePurchaseEnvelopes.category(forMerchant: capture.merchant, ledger: read.ledger),
                let envelope = try? NativePurchaseEnvelopes.envelope(for: category, read: read, today: today),
                envelope.remaining.currency == capture.amount.currency,
                let after = try? envelope.remaining.subtracting(capture.amount)
            else { return nil }
            return (envelope, after)
        }
    }
#endif
