#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeReconciliationHistory: View {
        let records: [Reconciliation]

        var body: some View {
            if !records.isEmpty {
                Section {
                    ForEach(records.reversed(), id: \.id) { record in
                        if let date = NativeFinancialDay.display(record.cutoff) {
                            DisclosureGroup {
                                value(record.statement, on: record.cutoff, as: .level, label: "Statement balance")
                                value(record.ledger, on: record.cutoff, as: .level, label: "Book balance")
                                if let difference = record.differenceIfAvailable {
                                    value(difference, on: record.cutoff, as: .change, label: "Difference")
                                }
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

        private func value(
            _ money: Money, on day: FinancialDate, as meaning: NativeFigure.Meaning, label: LocalizedStringKey
        ) -> some View {
            LabeledContent {
                NativeFigureAmount(money: money, day: day, meaning: meaning)
            } label: {
                Text.shell(label)
            }
        }
    }
#endif
