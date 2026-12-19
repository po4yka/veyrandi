#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeGoalForm: View {
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(\.dismiss) var dismiss
        @Environment(\.verticalSizeClass) var verticalSizeClass
        @Environment(\.amountsHidden) var hidden
        @State var input: NativeGoalInput
        @State private var drafts = NativeCurrencyDraft<(String, String, String)>()
        @State var amountText: String
        @State var deadlineDate: Date
        @State var showDeadline: Bool
        @State var showMonthly: Bool
        @State var reserveText: String
        @State var monthlyText: String
        @State var submission: NativePlanningSubmission<NativeGoalPrepared>?
        @State var invalid = false
        @State var askDiscard = false
        @State var initialContent: NativePlanningDraftContent?
        @State var firstSetAside: GoalAssignmentRoute?
        @State var nameDisplay = NativeRetainedNameInput()
        @State var typedAmount = false
        @State var editedExtra: String?
        @FocusState var focused: String?
        @State var recovery: NativePlanningDraftSession?
        let restoring: NativePlanningDraft?
        let inputLocale: Locale
        var saved: Bool { submission?.saved == true || recovery?.saved == true }
        var busy: Bool { submission?.isSubmitting == true || recovery?.busy == true }
        var prepared: NativeGoalPrepared? { submission?.pending }
        var failure: NativeLedgerSession.Failure? { submission?.failure }

        init(input: NativeGoalInput, locale: Locale, draft: NativePlanningDraft?, now: Date) {
            _input = State(initialValue: input); inputLocale = locale; restoring = draft
            let amount = input.original?.target.definition.target
            _amountText = State(initialValue: Self.text(amount, locale: locale))
            _showDeadline = State(initialValue: input.deadline != nil)
            _showMonthly = State(initialValue: input.monthlyContribution != nil)
            _reserveText = State(initialValue: Self.text(input.minimumReserve, locale: locale))
            _monthlyText = State(initialValue: Self.text(input.monthlyContribution, locale: locale))
            _deadlineDate = State(initialValue: input.deadline.flatMap(NativeFinancialDay.display) ?? now)
            if case .goal(_, let text, let enabled, let day, let extras) = draft?.content {
                _amountText = State(initialValue: text); _showDeadline = State(initialValue: enabled)
                _deadlineDate = State(initialValue: NativeFinancialDay.display(day) ?? now)
                _reserveText = State(initialValue: extras.reserveText)
                _monthlyText = State(initialValue: extras.monthlyText)
                _showMonthly = State(initialValue: extras.monthlyEnabled)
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
                                if restoring == nil, rawContent == initialContent {
                                    Task { if await recovery?.discard() == true { dismiss() } }
                                } else {
                                    askDiscard = true
                                }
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
            .onAppear { if initialContent == nil { initialContent = rawContent } }
            .onChange(of: focused) { _, _ in
                typedAmount = false; nameDisplay.reset()
            }
            .onChange(of: hidden) { _, _ in
                focused = nil; typedAmount = false; nameDisplay.reset()
            }
            .onChange(of: showDeadline) { _, enabled in
                input.deadline = enabled ? day(deadlineDate) : nil
                if enabled { showMonthly = false }
            }
            .onChange(of: showMonthly) { _, enabled in if enabled { showDeadline = false } }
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

        var nameText: Binding<String> {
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

        var editor: some View {
            ScrollViewReader { proxy in
                form.onChange(of: invalid || failure != nil) { _, shown in
                    if shown { proxy.scrollTo(Self.failureID, anchor: .top) }
                }
            }
        }

        static let failureID = "native.goal.failure.section"

        private var form: some View {
            LumenForm {
                if invalid || failure != nil { failureSection.lumenSectionID(Self.failureID) }
                Section {
                    nameField
                    currencyPicker
                    amountField
                    amountError
                    if !hidden, let amount, amount.isPositive {
                        NativePlanningProjection(draft: .goal(completeInput, amount))
                    }
                    Toggle(isOn: $showDeadline) { Text.shell("Set a deadline") }
                        .accessibilityIdentifier("native.goal.hasDeadline")
                    if showDeadline {
                        DatePicker(selection: $deadlineDate, displayedComponents: .date) {
                            Text.shell("Goal deadline")
                        }
                        .accessibilityIdentifier("native.goal.deadline")
                    }
                    Toggle(isOn: $showMonthly) { Text.shell("Set aside each month") }
                        .accessibilityIdentifier("native.goal.hasMonthly")
                    if showMonthly {
                        moneyField("Amount each month", text: $monthlyText, identifier: "native.goal.monthly")
                    }
                }
                .disabled(busy || prepared != nil)
                Section {
                    accountPicker
                    moneyField(
                        "Keep at least \u{00B7} optional", text: $reserveText, identifier: "native.goal.reserve")
                }
                .disabled(busy || prepared != nil)
                NativePlanningDraftFailure(recovery: recovery)
            }
            .accessibilityIdentifier("native.goal.form")
            .safeAreaBar(edge: .bottom) {
                if !usesCompactInputActions { inputActions }
            }
        }

        var usesCompactInputActions: Bool { verticalSizeClass == .compact && focused != nil }

        var inputActions: NativeGoalInputActions {
            NativeGoalInputActions(
                focused: focused != nil, retrying: prepared != nil,
                saveUnavailable: busy || ledger.isSaving || ledger.isLoading || (prepared == nil && amount == nil),
                identifier: "native.goal", done: { focused = nil }, save: save)
        }
    }

    extension NativeGoalForm {
        var amountField: some View {
            LabeledContent {
                TextField(
                    text: Binding(
                        get: { !hidden || (focused == "native.goal.amount" && typedAmount) ? amountText : "" },
                        set: { value in
                            guard !hidden || focused == "native.goal.amount" else { return }
                            typedAmount = true; amountText = value
                        }), prompt: Text(verbatim: "0")
                ) { Text.shell("Target amount").foregroundStyle(Lumen.secondaryInk) }
                .keyboardType(.numbersAndPunctuation).autocorrectionDisabled().multilineTextAlignment(.trailing)
                .accessibilityLabel(Text.shell("Target amount"))
                .focused($focused, equals: "native.goal.amount").accessibilityIdentifier("native.goal.amount")
            } label: {
                Text.shell("Target amount")
            }
        }

        var currency: Binding<String?> {
            Binding(get: { input.currency?.code }, set: chooseCurrency)
        }

        private func chooseCurrency(_ code: String?) {
            let next = code.flatMap(Currency.init(supportedCode:))
            guard next != input.currency else { return }
            focused = nil
            typedAmount = false
            nameDisplay.reset()
            (amountText, reserveText, monthlyText) = drafts.change(
                from: input.currency, to: next, current: (amountText, reserveText, monthlyText), empty: ("", "", ""))
            input.currency = next
            if let account = input.account,
                !savingsUnits.contains(where: { $0.id == account && $0.currency == next })
            {
                input.account = nil
            }
        }
        var amount: Money? {
            guard let currency = input.currency, !input.name.trimmingCharacters(in: .whitespaces).isEmpty,
                !showDeadline || input.deadline != nil, extras != nil
            else { return nil }
            return LocalizedMoneyInput.money(amountText, currency: currency, locale: inputLocale)
        }
        var extras: (reserve: Money?, monthly: Money?)? {
            guard let currency = input.currency else { return nil }
            func parse(_ text: String, required: Bool) -> Money?? {
                guard !text.trimmingCharacters(in: .whitespaces).isEmpty else { return required ? nil : .some(nil) }
                guard let money = LocalizedMoneyInput.money(text, currency: currency, locale: inputLocale),
                    !money.isNegative
                else { return nil }
                return .some(money)
            }
            guard let reserve = parse(reserveText, required: false) else { return nil }
            guard showMonthly else { return (reserve, nil) }
            guard let monthly = parse(monthlyText, required: true), monthly?.isPositive == true else { return nil }
            return (reserve, monthly)
        }
        var completeInput: NativeGoalInput {
            var value = input
            value.minimumReserve = extras?.reserve
            value.monthlyContribution = showMonthly ? extras?.monthly : nil
            return value
        }
        static func text(_ money: Money?, locale: Locale) -> String {
            money.map { LocalizedMoneyInput.text($0, locale: locale) } ?? ""
        }
        func day(_ date: Date) -> FinancialDate? {
            let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
            guard let year = parts.year, let month = parts.month, let day = parts.day else { return nil }
            return FinancialDate.ifValid(year: year, month: month, day: day)
        }
        var rawContent: NativePlanningDraftContent? {
            guard let date = day(deadlineDate) else { return nil }
            var value = completeInput; value.deadline = showDeadline ? date : nil
            return .goal(
                value, amountText: amountText, deadlineEnabled: showDeadline, deadlineDate: date,
                extras: .init(reserveText: reserveText, monthlyText: monthlyText, monthlyEnabled: showMonthly))
        }

        func reviewAgain() async {
            guard let fresh = input.startingFreshReviewIfAvailable() else { invalid = true; return }
            if let submission, !(await submission.reviewAgain()) { return }
            guard await recovery?.discard() == true else { return }
            input = fresh; invalid = false
            if let rawContent {
                let model = NativePlanningDraftSession(ledger: ledger)
                recovery = model
                await model.start(content: rawContent, locale: inputLocale)
            }
        }
        func save() {
            guard !busy else { return }
            focused = nil; nameDisplay.reset()
            do {
                let model = submission ?? NativePlanningSubmission<NativeGoalPrepared>(ledger: ledger)
                guard model.ledger === ledger else { invalid = true; return }
                submission = model
                if prepared == nil {
                    guard let read = ledger.financialRead, let amount else { invalid = true; return }
                    let review = try NativeGoalPreparation.prepare(
                        completeInput, amount: amount, read: read, deviceID: ledger.deviceID, at: ledger.now())
                    guard model.prepare(review) else { invalid = true; return }
                }
                focused = nil; invalid = false
                Task {
                    guard let recovery, let review = model.pending else { invalid = true; return }
                    if let rawContent { recovery.updateInput(rawContent) }
                    guard await recovery.stage(review.command, expectedBasis: review.expectedBasis, at: ledger.now())
                    else {
                        invalid = true; return
                    }
                    await model.submit(at: ledger.now())
                    if model.saved { await recovery.finishAccepted() }
                }
            } catch { invalid = true }
        }
    }

    struct GoalEditorRoute: Identifiable {
        let input: NativeGoalInput
        var id: UUID { input.operationID }
    }
#endif
