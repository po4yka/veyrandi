#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeWalletEnvelopeLine: View {
        let capture: NativeWalletCapture
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeCurrencySession) private var currencySession

        var body: some View {
            Group {
                switch line {
                case .value(let value)? where !hidden:
                    if value.after.isNegative {
                        Text.shell("Over \(value.envelope.name) by \(text.money(value.after.negated())) if confirmed")
                    } else {
                        Text.shell("\(text.money(value.after)) left in \(value.envelope.name) if confirmed")
                    }
                    allowance
                case .unavailable(.missingRate(let rate))?: NativeCheckGapText.budget(rate, text)
                case .unavailable(.currencySettingsUnavailable)?:
                    NativeCheckGapText.text(.currencySettingsUnavailable, text)
                default: EmptyView()
                }
            }
            .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
        }

        @ViewBuilder private var allowance: some View {
            if let line, let today = ledger.financialDay(referenceDate),
                case .value(let value)? = NativePurchaseChecks.allowanceLineIfAvailable(line, today: today)
            {
                if let short = value.shortBy {
                    Text.shell("\(text.money(value.perDay)) a day · Short by \(text.money(short)) if confirmed")
                } else {
                    let (before, after) = (text.spokenMoney(value.before), text.spokenMoney(value.perDay))
                    Text.shell("\(text.money(value.before)) → \(text.money(value.perDay)) a day if confirmed")
                        .accessibilityLabel(Text.shell("From \(before) to \(after) a day if confirmed"))
                }
            }
        }

        private var text: NativePurchaseText { .init(locale: locale, hidden: hidden) }

        private var line: NativeCheckLine<NativeEnvelopeAfter>? {
            guard let read = ledger.financialRead, let today = ledger.financialDay(referenceDate),
                let category = NativePurchaseEnvelopes.category(forMerchant: capture.merchant, ledger: read.ledger),
                let rates = NativeRatesToday.forPurchaseIfAvailable(
                    price: capture.amount, read: read, rates: currencySession?.value?.activeRates,
                    reportingCurrency: currencySession?.value?.reportingCurrency, today: today)
            else { return nil }
            return NativePurchaseChecks.envelopeLineIfAvailable(
                .init(price: capture.amount, category: category), read: read, rates: rates, today: today)
        }
    }
#endif
