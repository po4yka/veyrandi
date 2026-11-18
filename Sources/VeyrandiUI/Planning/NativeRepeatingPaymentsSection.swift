#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeRepeatingPaymentRoute: Identifiable, Hashable {
        let id: EntityID<RepeatingPayment>
    }

    /// The `Repeating payments` block of Planning. A row opens the rule sheet; the block is absent without a rule.
    struct NativeRepeatingPaymentsSection: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Binding var selected: NativeRepeatingPaymentRoute?

        private var rows: [NativeRepeatingPaymentRow] {
            guard let book = ledger.book, let day = NativeFinancialDay.current(referenceDate) else { return [] }
            return (try? NativeOccurrenceAgenda.rules(in: book, asOf: day)) ?? []
        }

        var body: some View {
            let found = rows
            if !found.isEmpty {
                Section {
                    ForEach(found) { row in
                        Button {
                            selected = .init(id: row.id)
                        } label: {
                            NativeRepeatingPaymentRowLabel(row: row, text: .init(locale: locale, hidden: hidden))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("native.repeating.row.\(row.id.rawValue.uuidString)")
                    }
                } header: {
                    Text.shell("Repeating payments").foregroundStyle(Lumen.secondaryInk)
                }
            }
        }
    }

    private struct NativeRepeatingPaymentRowLabel: View {
        let row: NativeRepeatingPaymentRow
        let text: NativeRepeatingPaymentText

        var body: some View {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: text.name(row.name))
                if !row.isOnce {
                    Text(verbatim: text.schedule(row.current.recurrence.terms.settings.schedule))
                        .font(.footnote).foregroundStyle(.secondary)
                }
                if let next = row.next {
                    Text(verbatim: "\(text.date(next.dueDate)) · \(text.amount(next))")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                if let word = stateWord {
                    Text(verbatim: word).font(.footnote).foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
        }

        /// An active rule with nothing overdue needs no word.
        private var stateWord: String? {
            if row.next?.status == .overdue { return text.status(.overdue) }
            return row.state == .active || row.isOnce ? nil : text.state(row.state)
        }
    }
#endif
