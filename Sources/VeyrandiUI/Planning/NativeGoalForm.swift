#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeGoalForm: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.dismiss) private var dismiss
        @Environment(\.verticalSizeClass) private var verticalSizeClass
        @Environment(\.amountsHidden) private var hidden
        @State private var input: NativeGoalInput
        @State private var amountText: String
        @State private var deadlineDate: Date
        @State private var showDeadline: Bool
        @State private var submission: NativeGoalSubmission?
        @State private var invalid = false
        @State private var askDiscard = false
        @State private var nameDisplay = NativeRetainedNameInput()
        @State private var typedAmount = false
        @FocusState private var focused: String?
        @State private var recovery: NativePlanningDraftSession?
        private let restoring: NativePlanningDraft?
        private let inputLocale: Locale
        private var saved: Bool { submission?.saved == true || recovery?.saved == true }
        private var busy: Bool { submission?.isSubmitting == true || recovery?.busy == true }
        private var prepared: NativeGoalPrepared? { submission?.pending }
        private var failure: NativeLedgerSession.Failure? { submission?.failure }

        init(input: NativeGoalInput, locale: Locale, draft: NativePlanningDraft?) {
            _input = State(initialValue: input); inputLocale = locale; restoring = draft
            let amount = input.original?.target.definition.target
            _amountText = State(
                initialValue: amount?.amount.decimalValue.formatted(
                    .number.locale(locale).precision(.fractionLength(amount?.currency.minorUnits ?? 2))) ?? "")
            _showDeadline = State(initialValue: input.deadline != nil)
            _deadlineDate = State(initialValue: input.deadline.flatMap(NativeFinancialDay.display) ?? Date())
            if case .goal(_, let text, let enabled, let day) = draft?.content {
                _amountText = State(initialValue: text); _showDeadline = State(initialValue: enabled)
                _deadlineDate = State(initialValue: NativeFinancialDay.display(day) ?? Date())
            }
        }

        var body: some View {
            NavigationStack {
                Group {
                    if saved {
                        completion
                    } else if recovery == nil || (recovery?.busy == true && submission == nil) {
                        ProgressView()
                    } else {
                        editor
                    }
                }
                .navigationTitle(Text.shell(input.original == nil ? "New goal" : "Edit goal"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    if !saved {
                        NativePlanningPauseAction(recovery: recovery, busy: busy) { dismiss() }
                        ToolbarItem(placement: .cancellationAction) {
                            Button {
                                askDiscard = true
                            } label: {
                                Text.shell("Cancel")
                            }
                            .disabled(busy || failure == .unknownOutcome)
                        }
                        if usesCompactInputActions { inputActions.toolbarContent }
                    }
                }
            }
            .nativePlanningDraftLifecycle(
                recovery: $recovery, restoring: restoring, input: rawContent, locale: inputLocale
            )
            .interactiveDismissDisabled(!saved)
            .onChange(of: focused) { _, _ in
                typedAmount = false; nameDisplay.reset()
            }
            .onChange(of: hidden) { _, _ in
                focused = nil; typedAmount = false; nameDisplay.reset()
            }
            .onChange(of: input.currency) { _, _ in focused = nil }
            .onChange(of: showDeadline) { _, enabled in input.deadline = enabled ? day(deadlineDate) : nil }
            .onChange(of: deadlineDate) { _, value in if showDeadline { input.deadline = day(value) } }
            .confirmationDialog(Text.shell("Discard these changes?"), isPresented: $askDiscard) {
                Button(role: .destructive) {
                    Task {
                        if let submission, !(await submission.reviewAgain()) { return }
                        guard await recovery?.discard() == true else { return }
                        dismiss()
                    }
                } label: {
                    Text.shell("Discard changes")
                }
                Button(role: .cancel) {
                } label: {
                    Text.shell("Keep editing")
                }
            }
        }

        private var nameText: Binding<String> {
            Binding(
                get: { nameDisplay.text(input.name, hidden: hidden, focused: focused == "native.goal.name") },
                set: { value in
                    guard
                        let replacement = nameDisplay.replace(
                            value, hidden: hidden, focused: focused == "native.goal.name")
                    else { return }
                    input.name = replacement
                })
        }

        private var editor: some View {
            Form {
                Section {
                    Text(verbatim: shell.space.name)
                    TextField(text: nameText) { Text.shell("Name") }
                        .focused($focused, equals: "native.goal.name").accessibilityIdentifier("native.goal.name")
                    currencyPicker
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
                NativePlanningDraftFailure(recovery: recovery)
                if invalid || failure != nil { failureSection }
            }
            .accessibilityIdentifier("native.goal.form")
            .safeAreaInset(edge: .bottom) {
                if !usesCompactInputActions { inputActions }
            }
        }

        private var usesCompactInputActions: Bool { verticalSizeClass == .compact && focused != nil }

        private var inputActions: NativeGoalInputActions {
            NativeGoalInputActions(
                focused: focused != nil, retrying: prepared != nil,
                saveUnavailable: busy || ledger.isSaving || ledger.isLoading || (prepared == nil && amount == nil),
                identifier: "native.goal", done: { focused = nil }, save: save)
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
                .keyboardType(.numbersAndPunctuation).autocorrectionDisabled().multilineTextAlignment(.trailing)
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
                        Task { await reviewAgain() }
                    } label: {
                        Text.shell("Review changes")
                    }.buttonStyle(.actionCapsule)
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
        private var rawContent: NativePlanningDraftContent? {
            guard let date = day(deadlineDate) else { return nil }
            var value = input; value.deadline = showDeadline ? date : nil
            return .goal(value, amountText: amountText, deadlineEnabled: showDeadline, deadlineDate: date)
        }

        private func reviewAgain() async {
            guard let fresh = try? input.startingFreshReview() else { invalid = true; return }
            if let submission, !(await submission.reviewAgain()) { return }
            guard await recovery?.discard() == true else { return }
            input = fresh; invalid = false
            if let rawContent {
                let model = NativePlanningDraftSession(ledger: ledger)
                recovery = model
                await model.start(content: rawContent, locale: inputLocale)
            }
        }
        private func save() {
            guard !busy else { return }
            focused = nil; nameDisplay.reset()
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
                Task {
                    guard let recovery, let review = model.pending else { invalid = true; return }
                    if let rawContent { recovery.updateInput(rawContent) }
                    guard await recovery.stage(review.command, expectedBasis: review.expectedBasis, at: Date()) else {
                        invalid = true; return
                    }
                    await model.submit(at: Date())
                    if model.saved { await recovery.finishAccepted() }
                }
            } catch { invalid = true }
        }
    }

    struct GoalEditorRoute: Identifiable {
        let input: NativeGoalInput
        var id: UUID { input.operationID }
    }
    private extension NativeGoalForm {
        var currencyPicker: some View {
            Menu {
                Picker(selection: currency) {
                    Text.shell("Choose currency").tag(Optional<String>.none)
                    NativeCurrencyOptions(identifier: "native.goal.currency")
                } label: {
                    Text.shell("Currency")
                }
            } label: {
                VStack(alignment: .leading, spacing: 8) {
                    Text.shell("Currency").foregroundStyle(Color.primary)
                    HStack(alignment: .firstTextBaseline) {
                        selectedCurrency.fixedSize(horizontal: false, vertical: true)
                        Image(systemName: "chevron.up.chevron.down").imageScale(.small).accessibilityHidden(true)
                    }
                    .foregroundStyle(Color.accentColor)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
            .disabled(input.original != nil).accessibilityIdentifier("native.goal.currency")
        }

        @ViewBuilder var selectedCurrency: some View {
            if let currency = input.currency {
                Text(verbatim: currency.code)
            } else {
                Text.shell("Choose currency")
            }
        }
    }
#endif
