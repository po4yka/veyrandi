#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeGoalForm: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.dismiss) private var dismiss
        @Environment(\.nativePalette) private var palette
        @Environment(\.amountsHidden) private var hidden
        @State private var input: NativeGoalInput
        @State private var amountText: String
        @State private var deadlineDate: Date
        @State private var showDeadline: Bool
        @State private var submission: NativeGoalSubmission?
        @State private var invalid = false
        @State private var askDiscard = false
        @State private var typedAmount = false
        @FocusState private var focused: String?
        private let inputLocale: Locale
        private var saved: Bool { submission?.saved == true }
        private var busy: Bool { submission?.isSubmitting == true }
        private var prepared: NativeGoalPrepared? { submission?.pending }
        private var failure: NativeLedgerSession.Failure? { submission?.failure }

        init(input: NativeGoalInput, locale: Locale) {
            _input = State(initialValue: input); inputLocale = locale
            let amount = input.original?.target.definition.target
            _amountText = State(
                initialValue: amount?.amount.decimalValue.formatted(
                    .number.locale(locale).precision(.fractionLength(amount?.currency.minorUnits ?? 2))) ?? "")
            _showDeadline = State(initialValue: input.deadline != nil)
            _deadlineDate = State(initialValue: input.deadline.flatMap(NativeFinancialDay.display) ?? Date())
        }

        var body: some View {
            NavigationStack {
                Group { if saved { completion } else { editor } }
                    .navigationTitle(Text.shell(input.original == nil ? "New goal" : "Edit goal"))
                    .toolbarTitleDisplayMode(.inline)
                    .toolbar {
                        if !saved {
                            ToolbarItem(placement: .cancellationAction) {
                                Button {
                                    askDiscard = true
                                } label: {
                                    Text.shell("Cancel")
                                }
                                .disabled(busy || failure == .unknownOutcome)
                            }
                            ToolbarItemGroup(placement: .keyboard) {
                                Spacer()
                                Button {
                                    focused = nil
                                } label: {
                                    Text.shell("Done")
                                }
                                .accessibilityIdentifier("native.goal.inputDone")
                            }
                        }
                    }
            }
            .interactiveDismissDisabled(!saved)
            .onChange(of: focused) { _, _ in typedAmount = false }
            .onChange(of: hidden) { _, _ in
                focused = nil; typedAmount = false
            }
            .onChange(of: input.currency) { _, _ in focused = nil }
            .onChange(of: showDeadline) { _, enabled in input.deadline = enabled ? day(deadlineDate) : nil }
            .onChange(of: deadlineDate) { _, value in if showDeadline { input.deadline = day(value) } }
            .confirmationDialog(Text.shell("Discard these changes?"), isPresented: $askDiscard) {
                Button(role: .destructive) {
                    dismiss()
                } label: {
                    Text.shell("Discard changes")
                }
                Button(role: .cancel) {
                } label: {
                    Text.shell("Keep editing")
                }
            }
        }

        private var editor: some View {
            Form {
                Section {
                    Text(verbatim: shell.space.name)
                    TextField(text: $input.name) { Text.shell("Name") }
                        .focused($focused, equals: "native.goal.name").accessibilityIdentifier("native.goal.name")
                    Picker(selection: currency) {
                        Text.shell("Choose currency").tag(Optional<String>.none)
                        NativeCurrencyOptions(identifier: "native.goal.currency")
                    } label: {
                        Text.shell("Currency")
                    }
                    .disabled(input.original != nil).accessibilityIdentifier("native.goal.currency")
                    LabeledContent {
                        Text(verbatim: inputLocale.decimalSeparator ?? ".")
                    } label: {
                        Text.shell("Decimal separator")
                    }
                    amountField
                    Toggle(isOn: $showDeadline) { Text.shell("Set a deadline") }
                        .accessibilityIdentifier("native.goal.hasDeadline")
                    if showDeadline {
                        DatePicker(selection: $deadlineDate, displayedComponents: .date) { Text.shell("Goal deadline") }
                            .accessibilityIdentifier("native.goal.deadline")
                    }
                    Text.shell("Saving a goal does not assign cash.").font(.footnote).foregroundStyle(.secondary)
                }
                .disabled(busy || prepared != nil)
                if invalid || failure != nil { failureSection }
            }
            .accessibilityIdentifier("native.goal.form")
            .safeAreaInset(edge: .bottom) {
                Button {
                    save()
                } label: {
                    Text.shell(prepared == nil ? "Save" : "Retry original save")
                        .font(.headline.weight(.bold)).foregroundStyle(ShellTint.ink(for: palette))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .disabled(busy || ledger.isSaving || ledger.isLoading || (prepared == nil && amount == nil))
                .accessibilityIdentifier("native.goal.save").padding().background(.background)
            }
        }

        private var amountField: some View {
            LabeledContent {
                TextField(
                    text: Binding(
                        get: { !hidden || (focused == "native.goal.amount" && typedAmount) ? amountText : "" },
                        set: { value in
                            guard !hidden || focused == "native.goal.amount" else { return }
                            typedAmount = true; amountText = value
                        })
                ) { Text.shell("Target amount") }
                .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                .focused($focused, equals: "native.goal.amount").accessibilityIdentifier("native.goal.amount")
            } label: {
                Text.shell("Target amount")
            }
        }

        private var failureSection: some View {
            Section {
                Text.shell(
                    failure == .unknownOutcome
                        ? "The save outcome is unknown. Retry the original command or check its outcome."
                        : "Check the goal fields and current source. Your entries remain available.")
                if prepared != nil, failure != .unknownOutcome {
                    Button {
                        submission?.reviewAgain()
                    } label: {
                        Text.shell("Review changes")
                    }
                    .buttonStyle(.actionCapsule)
                }
            }
            .accessibilityIdentifier("native.goal.failure")
        }

        private var completion: some View {
            Form {
                Section { Text.shell("Goal saved").accessibilityIdentifier("native.goal.saved") }
                Section {
                    Button {
                        dismiss()
                    } label: {
                        Text.shell("Done")
                    }.accessibilityIdentifier("native.goal.done")
                }
            }
        }
    }

    extension NativeGoalForm {
        private var currency: Binding<String?> {
            Binding(get: { input.currency?.code }, set: { input.currency = $0.flatMap { try? Currency(code: $0) } })
        }
        private var amount: Money? {
            guard let currency = input.currency, !input.name.trimmingCharacters(in: .whitespaces).isEmpty,
                !showDeadline || input.deadline != nil
            else { return nil }
            return try? LocalizedMoneyInput.parse(amountText, currency: currency, locale: inputLocale)
        }
        private func day(_ date: Date) -> FinancialDate? {
            let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
            guard let year = parts.year, let month = parts.month, let day = parts.day else { return nil }
            return try? .init(year: year, month: month, day: day)
        }
        private func save() {
            guard !busy else { return }
            do {
                let model = submission ?? NativeGoalSubmission(ledger: ledger)
                guard model.ledger === ledger else { invalid = true; return }
                submission = model
                if prepared == nil {
                    guard let read = ledger.financialRead, let amount else { invalid = true; return }
                    let review = try NativeGoalPreparation.prepare(
                        input, amount: amount, read: read, deviceID: ledger.deviceID, at: Date())
                    guard model.prepare(review) else { invalid = true; return }
                }
                focused = nil; invalid = false
                Task { await model.submit(at: Date()) }
            } catch { invalid = true }
        }
    }

    struct GoalEditorRoute: Identifiable {
        let input: NativeGoalInput
        var id: UUID { input.operationID }
    }
#endif
