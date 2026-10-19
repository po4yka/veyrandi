#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeBudgetForm: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var displayLocale
        @Environment(\.verticalSizeClass) private var verticalSizeClass
        @State private var input: NativeBudgetInput
        @State private var limitText: String
        @State private var capText: String
        @State private var interval: Int
        @State private var cycleUnit: BudgetCycleUnit
        @State private var submission: NativeBudgetSubmission?
        @State private var invalid = false
        @State private var askDiscard = false
        @State private var nameDisplay = NativeRetainedNameInput()
        @FocusState private var focused: String?
        @State private var typedFields: Set<String> = []
        @State private var recovery: NativePlanningDraftSession?
        private let restoring: NativePlanningDraft?
        private let inputLocale: Locale

        init(input: NativeBudgetInput, locale: Locale, draft: NativePlanningDraft?) {
            _input = State(initialValue: input); inputLocale = locale; restoring = draft
            func text(_ money: Money?) -> String {
                money?.amount.decimalValue.formatted(
                    .number.locale(locale)
                        .precision(.fractionLength(money?.currency.minorUnits ?? 2))) ?? ""
            }
            _limitText = State(initialValue: text(input.original?.schedule.limit))
            _capText = State(initialValue: text(input.original?.schedule.rollover.cap))
            let cycle = BudgetCycleUnit.split(input.cycle)
            _interval = State(initialValue: cycle.1); _cycleUnit = State(initialValue: cycle.0)
            if case .budget(_, let limit, let cap) = draft?.content {
                _limitText = State(initialValue: limit); _capText = State(initialValue: cap)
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
                .navigationTitle(Text.shell(input.original == nil ? "New budget" : "Edit budget"))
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
                        if usesCompactInputActions {
                            ToolbarItemGroup(placement: .confirmationAction) {
                                inputDoneAction
                                Button(action: save) {
                                    Text.shell(prepared == nil ? "Save" : "Retry original save")
                                        .fixedSize(horizontal: true, vertical: false)
                                        .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .disabled(saveUnavailable)
                                .accessibilityIdentifier("native.budget.save")
                            }
                        }
                    }
                }
            }
            .nativePlanningDraftLifecycle(
                recovery: $recovery, restoring: restoring, input: rawContent, locale: inputLocale
            )
            .interactiveDismissDisabled(!saved)
            .onChange(of: hidden) { _, _ in
                focused = nil; nameDisplay.reset()
            }
            .onChange(of: focused) { _, _ in clearPrivateInputPermission() }
            .onChange(of: input.currency) { _, _ in focused = nil }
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

        private var editor: some View {
            ScrollViewReader { proxy in
                Form {
                    identitySection
                    scheduleSection
                    NativePlanningDraftFailure(recovery: recovery)
                    if invalid || failure != nil {
                        Section {
                            Text.shell(
                                failure == .unknownOutcome
                                    ? "The save outcome is unknown. Retry the original command or check its outcome."
                                    : "Check the budget fields and current source. Your entries remain available.")
                            if prepared != nil, failure != .unknownOutcome {
                                Button {
                                    Task { await reviewAgain() }
                                } label: {
                                    Text.shell("Review changes")
                                }
                                .buttonStyle(.actionCapsule)
                            }
                        }
                        .accessibilityIdentifier("native.budget.failure")
                    }
                }
                .accessibilityIdentifier("native.budget.form")
                .safeAreaInset(edge: .bottom) {
                    if !usesCompactInputActions { footer }
                }
                .onGeometryChange(for: CGRect.self) { geometry in
                    let insets = geometry.safeAreaInsets, size = geometry.size
                    return CGRect(
                        x: insets.leading, y: insets.top, width: max(0, size.width - insets.leading - insets.trailing),
                        height: max(0, size.height - insets.top - insets.bottom))
                } action: { _ in
                    if let focused { proxy.scrollTo(focused, anchor: .center) }
                }
            }
        }

        private var scheduleSection: some View {
            Section {
                Picker(selection: $cycleUnit) {
                    ForEach(BudgetCycleUnit.allCases, id: \.self) { unit in
                        Text.shell(LocalizedStringKey(unit.rawValue)).tag(unit)
                    }
                } label: {
                    Text.shell("Cycle unit")
                }
                .accessibilityIdentifier("native.budget.cycle")
                Stepper(value: $interval, in: 1...1000) {
                    LabeledContent {
                        Text(interval, format: .number)
                    } label: {
                        Text.shell("Interval")
                    }
                }
                .accessibilityIdentifier("native.budget.interval")
                DatePicker(selection: date(\.anchor), displayedComponents: .date) { Text.shell("Anchor date") }
                    .accessibilityIdentifier("native.budget.anchor")
                DatePicker(selection: date(\.horizonEnd), displayedComponents: .date) { Text.shell("Horizon end") }
                    .accessibilityIdentifier("native.budget.horizon")
                Text.shell("Complete cycles may end after the selected horizon.")
                    .font(.footnote).foregroundStyle(.secondary)
                Picker(selection: $input.rollover) {
                    Text.shell("No rollover").tag(RolloverMode.none)
                    Text.shell("Positive rollover").tag(RolloverMode.positiveOnly)
                    Text.shell("Signed rollover").tag(RolloverMode.signed)
                } label: {
                    Text.shell("Rollover")
                }
                .accessibilityIdentifier("native.budget.rollover")
                if input.rollover != .none {
                    moneyField("Rollover cap", text: $capText, identifier: "native.budget.cap")
                }
            }
            .disabled(busy || prepared != nil)
        }

    }

    extension NativeBudgetForm {
        private var usesCompactInputActions: Bool { verticalSizeClass == .compact && focused != nil }

        private var saveUnavailable: Bool {
            busy || ledger.isSaving || ledger.isLoading || (prepared == nil && amounts == nil)
        }

        private var inputDoneAction: some View {
            Button {
                focused = nil
            } label: {
                Text.shell("Done").fixedSize(horizontal: true, vertical: false)
                    .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("native.budget.inputDone")
        }

        private var footer: some View {
            NativeBudgetInputFooter(
                showDone: focused != nil, retrying: prepared != nil, saveUnavailable: saveUnavailable,
                done: { focused = nil }, save: save)
        }

        private var identitySection: some View {
            Section {
                Text(verbatim: shell.space.name)
                Text.shell("Expense limit").font(.footnote).foregroundStyle(.secondary)
                TextField(text: nameText) { Text.shell("Name") }
                    .focused($focused, equals: "native.budget.name").accessibilityIdentifier("native.budget.name")
                    .id("native.budget.name")
                Picker(
                    selection: Binding<String?>(
                        get: { input.currency?.code },
                        set: { code in
                            input.currency = code.flatMap { try? Currency(code: $0) }
                        })
                ) {
                    Text.shell("Choose currency").tag(Optional<String>.none)
                    NativeCurrencyOptions(identifier: "native.budget.currency")
                } label: {
                    Text.shell("Currency")
                }
                .accessibilityIdentifier("native.budget.currency")
                LabeledContent {
                    Text(verbatim: inputLocale.decimalSeparator ?? ".")
                } label: {
                    Text.shell("Decimal separator")
                }
                moneyField("Limit", text: $limitText, identifier: "native.budget.limit")
            }
            .disabled(busy || prepared != nil)
        }

        private var prepared: NativeBudgetPrepared? { submission?.pending }
        private var saved: Bool { submission?.saved == true || recovery?.saved == true }
        private var busy: Bool { submission?.isSubmitting == true || recovery?.busy == true }
        private var failure: NativeLedgerSession.Failure? { submission?.failure }
        private func clearPrivateInputPermission() {
            typedFields.removeAll()
            nameDisplay.reset()
        }

        private var nameText: Binding<String> {
            Binding(
                get: { nameDisplay.text(input.name, hidden: hidden, focused: focused == "native.budget.name") },
                set: { value in
                    guard
                        let replacement = nameDisplay.replace(
                            value, hidden: hidden, focused: focused == "native.budget.name")
                    else { return }
                    input.name = replacement
                })
        }

        private var acceptedPlan: BudgetPlan? {
            guard saved, let book = ledger.book,
                let receipt = book.journal.first(where: { $0.command.identity.operationID == input.operationID }),
                let operation = receipt.command.operations.first(where: {
                    if case .budget(let value) = $0 { value.budget.id == input.budgetID } else { false }
                }), case .budget(let recorded) = operation
            else { return nil }
            let target = LedgerEntityReference.budget(.init(spaceID: book.spaceID, id: input.budgetID))
            let revision = book.revisions.first { $0.command.id == receipt.result.id && $0.target == target }?.revision
            return book.planning.budgets.first {
                $0.budget.id == input.budgetID && $0.budget.metadata.revision == revision
            }
                ?? recorded
        }
        private func acceptedSummary(_ plan: BudgetPlan) -> some View {
            Group {
                LabeledContent {
                    Text(
                        verbatim: NativePlanningOwnerLabel.text(
                            plan.budget.definition.name, kind: .budget, hidden: hidden, locale: displayLocale))
                } label: {
                    Text.shell("Name")
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier("native.budget.saved.name")
                LabeledContent {
                    Text(verbatim: plan.budget.definition.currency.code)
                } label: {
                    Text.shell("Currency")
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier("native.budget.saved.currency")
                if let limit = plan.schedule.limit {
                    LabeledContent {
                        if hidden {
                            Text.shell("Amounts are hidden")
                        } else {
                            Text(verbatim: Localizer(locale: inputLocale).money(limit)).monospacedDigit()
                        }
                    } label: {
                        Text.shell("Limit")
                    }
                    .accessibilityElement(children: .combine).accessibilityIdentifier("native.budget.saved.limit")
                }
            }
        }
        private var completion: some View {
            Form {
                Section {
                    Text.shell("Budget saved").accessibilityIdentifier("native.budget.saved")
                    if let plan = acceptedPlan { acceptedSummary(plan) }
                }
                Section {
                    Button {
                        dismiss()
                    } label: {
                        Text.shell("Done")
                    }
                    .accessibilityIdentifier("native.budget.done")
                }
            }
        }

    }

    extension NativeBudgetForm {
        private var amounts: NativeBudgetAmounts? {
            guard let currency = input.currency, !input.name.trimmingCharacters(in: .whitespaces).isEmpty,
                input.horizonEnd >= input.anchor
            else { return nil }
            do {
                let limit = try LocalizedMoneyInput.parse(limitText, currency: currency, locale: inputLocale)
                let cap =
                    input.rollover == .none || capText.isEmpty
                    ? nil
                    : try LocalizedMoneyInput.parse(capText, currency: currency, locale: inputLocale)
                return .init(limit: limit, cap: cap)
            } catch { return nil }
        }

        private var rawContent: NativePlanningDraftContent? {
            var value = input; value.cycle = cycleUnit.cycle(interval)
            return .budget(value, limitText: limitText, capText: capText)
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
                let model = submission ?? NativeBudgetSubmission(ledger: ledger)
                guard model.ledger === ledger else { invalid = true; return }
                submission = model
                if prepared == nil {
                    guard let read = ledger.financialRead, let amounts else { invalid = true; return }
                    input.cycle = cycleUnit.cycle(interval)
                    let review = try NativeBudgetPreparation.prepare(
                        input, amounts: amounts, read: read,
                        deviceID: ledger.deviceID, at: Date())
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

        private func moneyField(_ title: LocalizedStringKey, text: Binding<String>, identifier: String) -> some View {
            LabeledContent {
                TextField(
                    text: Binding(
                        get: {
                            !hidden || (focused == identifier && typedFields.contains(identifier))
                                ? text.wrappedValue : ""
                        },
                        set: { value in
                            guard !hidden || focused == identifier else { return }
                            typedFields.insert(identifier); text.wrappedValue = value
                        })
                ) { Text.shell(title) }
                .keyboardType(.numbersAndPunctuation).autocorrectionDisabled().multilineTextAlignment(.trailing)
                .focused($focused, equals: identifier).accessibilityIdentifier(identifier)
            } label: {
                Text.shell(title)
            }
            .id(identifier)
        }

        private func date(_ path: WritableKeyPath<NativeBudgetInput, FinancialDate>) -> Binding<Date> {
            Binding(
                get: { NativeFinancialDay.display(input[keyPath: path]) ?? Date() },
                set: { value in
                    let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: value)
                    guard let year = parts.year, let month = parts.month, let day = parts.day else { return }
                    guard let date = try? FinancialDate(year: year, month: month, day: day) else { return }
                    input[keyPath: path] = date
                })
        }
    }

#endif
