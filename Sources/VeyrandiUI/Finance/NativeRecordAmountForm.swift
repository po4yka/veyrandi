#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The amount and date of a linked refund or a deposit settlement. A rule failure keeps both fields. While amounts
    /// are hidden, the amount field shows only what the person types into it now; the stored amount stays.
    struct NativeRecordAmountForm: View {
        let title: LocalizedStringKey
        let help: LocalizedStringKey?
        let refusal: LocalizedStringKey
        let currency: Currency
        /// A form that opens as its own sheet has a Cancel. A pushed form has the Back button.
        let ownsSheet: Bool
        let prepare: (Money, FinancialDate, FinancialEngineRead, Date, UUID) throws -> LedgerCommand
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden
        @State private var commit = NativeRecordCommit()
        @State private var amount: String
        @State private var typed = false
        @State private var date: Date
        @FocusState private var focused: Bool

        init(
            title: LocalizedStringKey, help: LocalizedStringKey? = nil, refusal: LocalizedStringKey,
            currency: Currency, amount: String, date: Date, ownsSheet: Bool = false,
            prepare: @escaping (Money, FinancialDate, FinancialEngineRead, Date, UUID) throws -> LedgerCommand
        ) {
            self.title = title
            self.help = help
            self.refusal = refusal
            self.currency = currency
            self.ownsSheet = ownsSheet
            self.prepare = prepare
            _amount = State(initialValue: amount)
            _date = State(initialValue: date)
        }

        var body: some View {
            Form {
                // Retry reads the form again, so an edit after a failed save is not replaced by the older input.
                NativeRecordCommitFailure(commit: commit) { save() }
                Section {
                    TextField(text: shownAmount) { Text.shell("Amount") }
                        .keyboardType(.decimalPad)
                        .focused($focused)
                        .monospacedDigit()
                        .accessibilityIdentifier("native.record.linked.amount")
                    DatePicker(selection: $date, displayedComponents: .date) { Text.shell("Date") }
                        .accessibilityIdentifier("native.record.linked.date")
                } footer: {
                    if commit.rejected {
                        Text.shell(refusal)
                    } else if let help {
                        Text.shell(help)
                    }
                }
            }
            .onChange(of: focused) { _, _ in typed = false }
            .onChange(of: hidden) { _, _ in
                focused = false; typed = false
            }
            .navigationTitle(Text.shell(title))
            .toolbarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(commit.locked)
            .interactiveDismissDisabled(commit.locked)
            // A refused save leaves no kept review after the form closes.
            .onDisappear { Task { await commit.release(ledger: ledger) } }
            .toolbar {
                if ownsSheet {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
                        .disabled(commit.locked)
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        save()
                    } label: {
                        Text.shell("Save")
                    }
                    .disabled(commit.locked)
                    .accessibilityIdentifier("native.record.linked.save")
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button {
                        focused = false
                    } label: {
                        Text.shell("Done")
                    }
                }
            }
        }

        private var shownAmount: Binding<String> {
            Binding(
                get: { !hidden || (focused && typed) ? amount : "" },
                set: { value in
                    guard !hidden || focused else { return }
                    typed = true
                    amount = value
                })
        }

        private func save() {
            Task {
                await finish(
                    commit.submit(ledger: ledger) { read, instant, id in
                        guard let day = NativeFinancialDay.from(date) else {
                            throw DomainValidationError.invalidValue("record date")
                        }
                        let money = try LocalizedMoneyInput.parse(amount, currency: currency, locale: locale)
                        return try prepare(money, day, read, instant, id)
                    })
            }
        }

        private func finish(_ accepted: Bool) { if accepted { dismiss() } }
    }
#endif
