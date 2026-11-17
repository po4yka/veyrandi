#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// One account row of a Lumen card: the monogram in the color of the account, the name and currency, and the
    /// balance at the trailing edge, so that the balances of a card align in one column.
    /// It shows the same facts as `NativeAccountRow` in the Lumen figure style.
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
            return
                (try? NativeAccountUnitLabel.text(
                    for: .init(spaceID: book.spaceID, id: unit.id), in: book, hidden: true, locale: locale))
                ?? Localizer(locale: locale)("Unavailable")
        }

        private var balance: Money? {
            guard let day = cutoff else { return nil }
            let reference = ScopedReference<AccountUnit>(spaceID: book.spaceID, id: unit.id)
            guard let read = try? book.balance(for: reference, asOf: day) else { return nil }
            if case .anchored(let money) = read.basis { return money }
            return nil
        }

        /// The color of the account; hidden mode shows no color, as every other mark.
        private var hue: Color? {
            guard !hidden, let index = book.accounts.firstIndex(where: { $0.id == unit.account.id }) else { return nil }
            return LumenAccountMonogram.hue(at: index)
        }

        var body: some View {
            HStack(alignment: textSize.isAccessibilitySize ? .top : .center, spacing: 12) {
                LumenAccountMonogram(name: hidden ? "" : name, hue: hue)
                    .dynamicTypeSize(...LumenAccountMonogram.largest)
                layout {
                    identity
                    if !textSize.isAccessibilitySize { Spacer(minLength: 8) }
                    balanceText.layoutPriority(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 8)
            .frame(minHeight: 60)
            .contentShape(.rect)
            .accessibilityElement(children: .combine)
        }

        /// The identifier marks a shown balance only, and VoiceOver reads the balance text, as in `NativeAccountRow`;
        /// the account rows of other screens read the same words.
        @ViewBuilder private var balanceText: some View {
            let text = LumenMoneyText(money: balance, currency: unit.currency, size: .row)
                .accessibilityLabel(Text(verbatim: amountLabel))
            if !hidden, balance != nil {
                text.accessibilityIdentifier("native.account.balance")
            } else {
                text
            }
        }

        private var amountLabel: String {
            let localizer = Localizer(locale: locale)
            if hidden { return localizer("Amounts are hidden") }
            return balance.map { localizer.money($0) } ?? localizer("Unavailable")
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
#endif
