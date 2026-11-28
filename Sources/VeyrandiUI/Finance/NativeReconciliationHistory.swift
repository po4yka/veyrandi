#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeReconciliationHistory: View {
        let records: [Reconciliation]
        @Environment(\.locale) private var locale

        var body: some View {
            if !records.isEmpty {
                Section {
                    ForEach(records.reversed(), id: \.id) { record in
                        if let date = NativeFinancialDay.display(record.cutoff) {
                            DisclosureGroup {
                                value(record.statement, label: "Statement balance")
                                value(record.ledger, label: "Book balance")
                                if let difference = difference(of: record) { value(difference, label: "Difference") }
                            } label: {
                                Text(date, format: .dateTime.year().month().day())
                            }
                            .accessibilityIdentifier("native.account.reconciliation.\(record.id.rawValue.uuidString)")
                        }
                    }
                } header: {
                    Text.shell("History")
                }
            }
        }

        private func difference(of record: Reconciliation) -> Money? {
            do {
                return try record.difference
            } catch {
                NativeFailureLog.record("reconciliation history difference", error)
                return nil
            }
        }

        private func value(_ money: Money, label: LocalizedStringKey) -> some View {
            LabeledContent {
                Text(verbatim: Localizer(locale: locale).money(money)).monospacedDigit()
            } label: {
                Text.shell(label)
            }
        }
    }
#endif
