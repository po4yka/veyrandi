#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct LumenAccountRow: View {
        let book: LedgerBook
        let unit: AccountUnit
        let cutoff: FinancialDate?
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dynamicTypeSize) private var textSize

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
            HStack(alignment: textSize.isAccessibilitySize ? .top : .center, spacing: 12) {
                LumenAccountMonogram(name: hidden ? "" : name)
                    .dynamicTypeSize(...LumenAccountMonogram.largest)
                layout {
                    identity
                    if !textSize.isAccessibilitySize { Spacer(minLength: 8) }
                    NativeAccountBalance(book: book, unit: unit, cutoff: cutoff, lumen: true).layoutPriority(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 8)
            .frame(minHeight: 60)
            .contentShape(.rect)
            .accessibilityElement(children: .combine)
        }

        private var layout: AnyLayout {
            textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
                : AnyLayout(HStackLayout(spacing: 0))
        }

        private var identity: some View {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: name).font(.body.weight(.medium)).foregroundStyle(.primary)
                    .lineLimit(textSize.isAccessibilitySize ? nil : 2)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 4) { captions(separated: true) }
                    VStack(alignment: .leading, spacing: 2) { captions(separated: false) }
                }
                .font(.caption)
                .foregroundStyle(Lumen.secondaryInk)
            }
        }

        @ViewBuilder private func captions(separated: Bool) -> some View {
            let excluded = account?.inclusion.inTotals == false
            if !hidden { Text(verbatim: unit.currency.code) }
            if separated && !hidden && excluded { Text(verbatim: "·").accessibilityHidden(true) }
            if excluded { Text.shell("Not in totals") }
        }
    }
    struct NativeAccountBalance: View {
        let book: LedgerBook
        let unit: AccountUnit
        let cutoff: FinancialDate?
        var lumen = false

        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.lifeTimeUnit) private var lifeTimeUnit
        @Environment(\.nativeLifeTime) private var lifeTime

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
            if lifeTimeUnit, let value = lifeTime?.value(of: balance, on: date) {
                Text(verbatim: text("\(text.lifeTime(value)) stored"))
                    .font(lumen ? Lumen.figureFont(17, weight: .semibold, relativeTo: .body) : .body)
                    .monospacedDigit()
                    .accessibilityLabel(Text(verbatim: text("\(text.lifeTimeLong(value)) stored")))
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
