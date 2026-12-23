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
            let today = ledger.financialDay(referenceDate)
            let courses = NativeChargeCourse.courses(in: found.isEmpty ? nil : ledger.book, on: today)
            if !found.isEmpty {
                Section {
                    ForEach(found) { row in
                        Button {
                            selected = .init(id: row.id)
                        } label: {
                            NativeRepeatingPaymentRowLabel(
                                row: row, name: hidden ? numbers.payment(row.id, locale: locale) : row.name,
                                text: .init(locale: locale, hidden: hidden, figures: figures, today: today),
                                course: courses[row.id])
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
        let course: NativeChargeCourse?
        @Environment(NativeLedgerSession.self) private var ledger

        var body: some View {
            NativePlanRow(
                identity: row.identity(in: ledger.book),
                course: course, stopped: row.isStopped, name: name,
                details: [stateWord, row.next.map { text.date($0.dueDate) }].compactMap(\.self),
                schedule: row.isOnce ? nil : text.schedule(row.current.recurrence.terms.settings.schedule)
            ) {
                if let next = row.next {
                    Text(verbatim: text.amount(next)).monospacedDigit()
                        .accessibilityLabel(Text(verbatim: text.spoken(next)))
                }
            }
        }

        private var stateWord: String? {
            if row.next?.status == .overdue { return text.status(.overdue) }
            return row.state == .active || row.isOnce ? nil : text.state(row.state)
        }
    }

    extension NativeRepeatingPaymentRow {
        var isStopped: Bool {
            switch state {
            case .pausedSince, .paused, .ended: true
            case .active, .pausesFrom, .ending: false
            }
        }

        func identity(in book: LedgerBook?) -> NativeEntityIdentity {
            guard let id = current.category?.id,
                let category = book?.catalog.categories.first(where: { $0.id == id })
            else { return isIncome ? .income : .uncategorized }
            return .of(category)
        }
    }
#endif
