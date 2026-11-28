#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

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
                        let over = value.after.negated()
                        Text.shell("Over \(value.envelope.name) by \(text.money(over)) if confirmed")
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
            .font(.footnote).foregroundStyle(Lumen.secondaryInk)
        }

        @ViewBuilder private var allowance: some View {
            if case .value(let value)? = allowanceLine {
                if let short = value.shortBy {
                    Text.shell("\(text.money(value.perDay)) a day · Short by \(text.money(short)) if confirmed")
                } else {
                    Text.shell("\(text.money(value.before)) → \(text.money(value.perDay)) a day if confirmed")
                }
            }
        }

        private var allowanceLine: NativeCheckLine<NativeAllowanceAfter>? {
            guard let line, let today = NativeFinancialDay.current(referenceDate) else { return nil }
            do {
                return try NativePurchaseChecks.allowanceLine(line, today: today)
            } catch {
                NativeFailureLog.record("wallet allowance line", error)
                return nil
            }
        }

        private var text: NativePurchaseText { .init(locale: locale, hidden: hidden) }

        private var line: NativeCheckLine<NativeEnvelopeAfter>? {
            guard let read = ledger.financialRead, let today = NativeFinancialDay.current(referenceDate),
                let category = NativePurchaseEnvelopes.category(forMerchant: capture.merchant, ledger: read.ledger)
            else { return nil }
            do {
                let rates = try NativeRatesToday.forPurchase(
                    price: capture.amount, read: read, rates: currencySession?.value?.activeRates,
                    reportingCurrency: currencySession?.value?.reportingCurrency, today: today)
                return try NativePurchaseChecks.envelopeLine(
                    .init(price: capture.amount, category: category), read: read, rates: rates, today: today)
            } catch {
                NativeFailureLog.record("wallet envelope line", error)
                return nil
            }
        }
    }
#endif
