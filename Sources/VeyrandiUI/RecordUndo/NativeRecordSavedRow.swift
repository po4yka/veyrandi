#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    struct NativeRecordSavedRow: View {
        let event: LedgerEvent
        let book: LedgerBook
        @Environment(ShellState.self) private var shell: ShellState?
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            Button {
                shell?.showRecords(on: event.dates.financialDate)
            } label: {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 0) {
                        name.font(.subheadline).lineLimit(1)
                        Text(verbatim: day).font(.footnote).foregroundStyle(Lumen.secondaryInk).lineLimit(1)
                    }
                    Spacer(minLength: 4)
                    amount.font(.subheadline.monospacedDigit()).lineLimit(1)
                }
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityHint(Text.shell("Shows the record in Transactions"))
        }

        private var category: VeyrandiCore.Category? {
            guard event.content.classifications.count == 1,
                let reference = event.content.classifications.first?.category
            else { return nil }
            return book.catalog.categories.first { $0.id == reference.id }
        }

        private var name: Text {
            if let category { return Text(verbatim: NativeNameMask.name(category.name, hidden: hidden)) }
            let moves = event.content.movements
            if moves.contains(where: { $0.amount.isPositive }), moves.contains(where: { $0.amount.isNegative }) {
                return Text.shell("Transfer")
            }
            return Text.shell(moves.contains { $0.amount.isPositive } ? "Income" : "Expense")
        }

        private var day: String {
            guard let date = NativeFinancialDay.display(event.dates.financialDate) else { return "" }
            return date.formatted(.dateTime.day().month(.wide).locale(locale))
        }

        @ViewBuilder private var amount: some View {
            if hidden {
                Text(verbatim: "••••").accessibilityLabel(Text.shell("Amount hidden"))
            } else if let value = shownAmount {
                Text(verbatim: Localizer(locale: locale).money(value, signed: true))
            }
        }

        private var shownAmount: Money? {
            let moves = event.content.movements
            return (moves.first { $0.amount.isNegative } ?? moves.first)?.amount
        }
    }
#endif
