#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeRepeatingPaymentRoute: Identifiable, Hashable {
        let id: EntityID<RepeatingPayment>
    }

    struct NativeRepeatingPaymentsSection: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures
        @Binding var selected: NativeRepeatingPaymentRoute?

        private var rows: [NativeRepeatingPaymentRow] {
            guard let book = ledger.book, let day = ledger.financialDay(referenceDate) else { return [] }
            return NativeOccurrenceAgenda.rulesIfAvailable(in: book, asOf: day)
        }

        var body: some View {
            let found = rows
            let numbers = NativePlanNumbers(hidden ? ledger.book?.planning : nil)
            if !found.isEmpty {
                Section {
                    ForEach(found) { row in
                        Button {
                            selected = .init(id: row.id)
                        } label: {
                            NativeRepeatingPaymentRowLabel(
                                row: row, name: hidden ? numbers.payment(row.id, locale: locale) : row.name,
                                text: .init(
                                    locale: locale, hidden: hidden, figures: figures,
                                    today: ledger.financialDay(referenceDate)))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("native.repeating.row.\(row.id.rawValue.uuidString)")
                    }
                } header: {
                    Text.shell(
                        found.contains(where: \.isIncome) ? "Repeating payments and income" : "Repeating payments"
                    )
                    .foregroundStyle(Lumen.secondaryInk)
                }
            }
        }
    }

    private struct NativeRepeatingPaymentRowLabel: View {
        let row: NativeRepeatingPaymentRow
        let name: String
        let text: NativeRepeatingPaymentText

        var body: some View {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: name)
                if !row.isOnce {
                    Text(verbatim: text.schedule(row.current.recurrence.terms.settings.schedule))
                        .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                }
                if let next = row.next {
                    Text(verbatim: "\(text.date(next.dueDate)) · \(text.amount(next))")
                        .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                        .accessibilityLabel(Text(verbatim: "\(text.date(next.dueDate)), \(text.spoken(next))"))
                }
                if let word = stateWord {
                    Text(verbatim: word).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
        }

        private var stateWord: String? {
            if row.next?.status == .overdue { return text.status(.overdue) }
            return row.state == .active || row.isOnce ? nil : text.state(row.state)
        }
    }
#endif
