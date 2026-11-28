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
        @State private var showMonthly: Bool
        @State private var reserveText: String
        @State private var monthlyText: String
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
            _amountText = State(initialValue: Self.text(amount, locale: locale))
            _showDeadline = State(initialValue: input.deadline != nil)
            _showMonthly = State(initialValue: input.monthlyContribution != nil)
            _reserveText = State(initialValue: Self.text(input.minimumReserve, locale: locale))
            _monthlyText = State(initialValue: Self.text(input.monthlyContribution, locale: locale))
            _deadlineDate = State(initialValue: input.deadline.flatMap(NativeFinancialDay.display) ?? Date())
            if case .goal(_, let text, let enabled, let day, let extras) = draft?.content {
                _amountText = State(initialValue: text); _showDeadline = State(initialValue: enabled)
                _deadlineDate = State(initialValue: NativeFinancialDay.display(day) ?? Date())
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
            .onChange(of: input.currency) { _, _ in
                focused = nil
                if let account = input.account,
                    !savingsUnits.contains(where: { $0.id == account && $0.currency == input.currency })
                {
                    input.account = nil
                }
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
            LumenForm {
                Section {
                    Text(verbatim: shell.space.name)
                    TextField(text: nameText) { Text.shell("Name").foregroundStyle(Lumen.secondaryInk) }
                        .focused($focused, equals: "native.goal.name").accessibilityIdentifier("native.goal.name")
                    currencyPicker
                    LabeledContent {
                        Text(verbatim: inputLocale.decimalSeparator ?? ".").foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Decimal separator")
                    }
                    amountField
                    Toggle(isOn: $showDeadline) { Text.shell("Set a deadline") }
                        .accessibilityIdentifier("native.goal.hasDeadline")
                    if showDeadline {
                        DatePicker(selection: $deadlineDate, displayedComponents: .date) {
                            Text.shell("Goal deadline")
                        }
                        .accessibilityIdentifier("native.goal.deadline")
                    }
                    Toggle(isOn: $showMonthly) { Text.shell("Contribute monthly") }
                        .accessibilityIdentifier("native.goal.hasMonthly")
                    if showMonthly {
                        moneyField("Monthly contribution", text: $monthlyText, identifier: "native.goal.monthly")
                    }
                    Text.shell("Saving a goal does not assign cash.").font(.footnote).foregroundStyle(
                        Lumen.secondaryInk)
                }
                .disabled(busy || prepared != nil)
                Section {
                    accountPicker
                    moneyField(
                        "Minimum reserve \u{00B7} optional", text: $reserveText, identifier: "native.goal.reserve")
                }
                .disabled(busy || prepared != nil)
                NativePlanningDraftFailure(recovery: recovery)
                if invalid || failure != nil { failureSection }
            }
            .accessibilityIdentifier("native.goal.form")
            .safeAreaBar(edge: .bottom) {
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
    }

    extension NativeGoalForm {
        private var amountField: some View {
            LabeledContent {
                TextField(
                    text: Binding(
                        get: { !hidden || (focused == "native.goal.amount" && typedAmount) ? amountText : "" },
                        set: { value in
                            guard !hidden || focused == "native.goal.amount" else { return }
                            typedAmount = true; amountText = value
                        })
                ) { Text.shell("Target amount").foregroundStyle(Lumen.secondaryInk) }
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
            LumenForm {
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

        private var currency: Binding<String?> {
            Binding(get: { input.currency?.code }, set: { input.currency = $0.flatMap { Currency(isoCode: $0) } })
        }
        private var amount: Money? {
            guard let currency = input.currency, !input.name.trimmingCharacters(in: .whitespaces).isEmpty,
                !showDeadline || input.deadline != nil, extras != nil
            else { return nil }
            return LocalizedMoneyInput.money(amountText, currency: currency, locale: inputLocale)
        }
        private var extras: (reserve: Money?, monthly: Money?)? {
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
        private var completeInput: NativeGoalInput {
            var value = input
            value.minimumReserve = extras?.reserve
            value.monthlyContribution = showMonthly ? extras?.monthly : nil
            return value
        }
        static func text(_ money: Money?, locale: Locale) -> String {
            money.map { LocalizedMoneyInput.text($0, locale: locale) } ?? ""
        }
        private func day(_ date: Date) -> FinancialDate? {
            let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
            guard let year = parts.year, let month = parts.month, let day = parts.day else { return nil }
            return FinancialDate(checkedYear: year, month: month, day: day)
        }
        private var rawContent: NativePlanningDraftContent? {
            guard let date = day(deadlineDate) else { return nil }
            var value = completeInput; value.deadline = showDeadline ? date : nil
            return .goal(
                value, amountText: amountText, deadlineEnabled: showDeadline, deadlineDate: date,
                extras: .init(reserveText: reserveText, monthlyText: monthlyText, monthlyEnabled: showMonthly))
        }

        private func reviewAgain() async {
            let fresh: NativeGoalInput
            do {
                fresh = try input.startingFreshReview()
            } catch {
                NativeFailureLog.record("goal form fresh review", error)
                invalid = true
                return
            }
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
                        completeInput, amount: amount, read: read, deviceID: ledger.deviceID, at: Date())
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
        var savingsUnits: [AccountUnit] {
            guard let book = ledger.book, let currency = input.currency else { return [] }
            return book.units.filter { unit in
                (unit.metadata.state.isActive && unit.currency == currency
                    && book.accounts.contains {
                        $0.id == unit.account.id && $0.metadata.state.isActive && $0.inclusion.liquidFunding
                    }) || unit.id == input.account
            }
        }

        var accountPicker: some View {
            Picker(selection: $input.account) {
                Text.shell("None").tag(EntityID<AccountUnit>?.none)
                ForEach(savingsUnits, id: \.id) { unit in
                    Text(verbatim: accountName(unit)).tag(Optional(unit.id))
                }
            } label: {
                Text.shell("Savings account")
            }
            .frame(minHeight: 44)
            .accessibilityIdentifier("native.goal.account")
        }

        func accountName(_ unit: AccountUnit) -> String {
            guard let book = ledger.book,
                let name = NativeRecordedRead.value(
                    "goal form account label",
                    {
                        try NativeAccountUnitLabel.text(
                            for: .init(spaceID: unit.metadata.spaceID, id: unit.id), in: book, hidden: hidden,
                            locale: inputLocale)
                    })
            else { return unit.currency.code }
            return name
        }

        func moneyField(_ title: LocalizedStringKey, text: Binding<String>, identifier: String) -> some View {
            LabeledContent {
                TextField(
                    text: Binding(
                        get: { !hidden || focused == identifier ? text.wrappedValue : "" },
                        set: { value in
                            guard !hidden || focused == identifier else { return }
                            text.wrappedValue = value
                        })
                ) { Text.shell(title).foregroundStyle(Lumen.secondaryInk) }
                .keyboardType(.numbersAndPunctuation).autocorrectionDisabled().multilineTextAlignment(.trailing)
                .focused($focused, equals: identifier).accessibilityIdentifier(identifier)
            } label: {
                Text.shell(title)
            }
        }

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
