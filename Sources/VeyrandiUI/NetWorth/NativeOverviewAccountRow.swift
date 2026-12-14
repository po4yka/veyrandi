#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOverviewAccountRow: View {
        let book: LedgerBook
        let unit: AccountUnit
        let cutoff: FinancialDate?
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        private var account: Account? { book.accounts.first { $0.id == unit.account.id } }

        private var name: String {
            guard hidden else { return account?.name ?? unit.currency.code }
            do {
                return try NativeAccountUnitLabel.text(
                    for: .init(spaceID: book.spaceID, id: unit.id), in: book, hidden: true, locale: locale)
            } catch {
                NativeFailureLog.record("account unit label", error)
                return Localizer(locale: locale)("Unavailable")
            }
        }

        var body: some View {
            LumenAccountRow(name: name, currency: unit.currency, excluded: account?.inclusion.inTotals == false) {
                NativeAccountBalance(book: book, unit: unit, cutoff: cutoff, lumen: true)
            }
        }
    }

    struct NativeAccountBalance: View {
        let book: LedgerBook
        let unit: AccountUnit
        let cutoff: FinancialDate?
        var lumen = false

        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures

        var body: some View {
            if hidden {
                if lumen {
                    LumenMoneyText(money: nil, currency: unit.currency, size: .row)
                } else {
                    Text(HeroFigure.parts(for: .hidden(unit.currency), locale: locale))
                        .accessibilityLabel(Text.shell("Amounts are hidden"))
                }
            } else if let cutoff, let balance = balance(on: cutoff) {
                shown(balance, on: cutoff)
                    .accessibilityIdentifier("native.account.balance")
            } else {
                Text.shell("Unavailable")
            }
        }

        @ViewBuilder private func shown(_ balance: Money, on date: FinancialDate) -> some View {
            let text = Localizer(locale: locale)
            if let time = figures.text(balance, on: date, as: .level, estimated: false) {
                Text(verbatim: text("\(time.shown) stored"))
                    .font(lumen ? Lumen.figureFont(17, weight: .semibold, relativeTo: .body) : .body)
                    .monospacedDigit()
                    .accessibilityLabel(Text(verbatim: text("\(time.spoken) stored")))
            } else if lumen {
                LumenMoneyText(money: balance, size: .row)
                    .accessibilityLabel(Text(verbatim: text.money(balance)))
            } else {
                Text(verbatim: text.money(balance)).monospacedDigit().lineLimit(1)
            }
        }

        private func balance(on day: FinancialDate) -> Money? {
            let reference = ScopedReference<AccountUnit>(spaceID: book.spaceID, id: unit.id)
            do {
                let read = try book.balance(for: reference, asOf: day)
                guard case .anchored(let money) = read.basis else { return nil }
                return money
            } catch {
                NativeFailureLog.record("account row balance", error)
                return nil
            }
        }
    }
#endif
