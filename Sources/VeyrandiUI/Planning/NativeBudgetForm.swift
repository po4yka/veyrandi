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
        @Environment(NativeBudgetUndoNotice.self) private var notice: NativeBudgetUndoNotice?
        @State private var input: NativeBudgetInput
        @State private var limitText: String
        @State private var capText: String
        @State private var envelopeTexts: [EntityID<BudgetRule>: String]
        @State private var warnings: [NativeBudgetWarning]?
        @State private var interval: Int
        @State private var cycleUnit: BudgetCycleUnit
        @State private var submission: NativeBudgetSubmission?
        @State private var invalid = false
        @State private var askDiscard = false
        @State private var nameDisplay = NativeRetainedNameInput()
        @FocusState private var focused: String?
        @State private var typedFields: Set<String> = []
        @State private var recovery: NativePlanningDraftSession?
        /// The Remove group holds a removal whose save outcome is unknown.
        @State private var removeLocked = false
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
            let limits = Dictionary(
                (input.original?.rules ?? []).map { ($0.id, text($0.limit)) }
            ) { first, _ in first }
            _envelopeTexts = State(
                initialValue: limits.filter { id, _ in input.envelopes.contains { $0.ruleID == id } })
            let cycle = BudgetCycleUnit.split(input.cycle)
            _interval = State(initialValue: cycle.1); _cycleUnit = State(initialValue: cycle.0)
            if case .budget(_, let limit, let cap, let envelopes) = draft?.content {
                _limitText = State(initialValue: limit); _capText = State(initialValue: cap)
                _envelopeTexts = State(initialValue: envelopes)
            }
        }

        var body: some View {
            NavigationStack {
                Group {
                    if saved {
                        NativeBudgetCompletion(
                            budgetID: input.budgetID, operationID: input.operationID, inputLocale: inputLocale
                        ) { dismiss() }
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
                        NativePlanningPauseAction(recovery: recovery, busy: busy || removeLocked) { dismiss() }
                        ToolbarItem(placement: .cancellationAction) {
                            Button {
                                askDiscard = true
                            } label: {
                                Text.shell("Cancel")
                            }
                            .disabled(busy || failure == .unknownOutcome || removeLocked)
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
                                .accessibilityHint(Text(verbatim: saveReason ?? ""))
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
            // A direct save, a Review changes that finds the save stored, and a draft status check all end here.
            .onChange(of: saved) { _, isSaved in
                guard isSaved else { return }
                notice?.postSave(original: input.original, budgetID: input.budgetID, read: ledger.financialRead)
            }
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
                    draftSections
                }
                .accessibilityIdentifier("native.budget.form")
                .budgetCheck($warnings, input: checkInput, amounts: checkAmounts)
                .safeAreaInset(edge: .bottom) {
                    if !usesCompactInputActions { footer }
                }
                .onScrollGeometryChange(for: CGRect?.self) { geometry in
                    NativeBudgetInputViewport.frame(
                        containerSize: geometry.containerSize, contentInsets: geometry.contentInsets)
                } action: { _, viewport in
                    guard viewport != nil, let focused else { return }
                    proxy.scrollTo(focused, anchor: .center)
                }
            }
        }

    }

    extension NativeBudgetForm {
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
                NativeBudgetDatePicker(title: "Anchor date", selection: date(\.anchor), day: input.anchor)
                    .accessibilityIdentifier("native.budget.anchor")
                NativeBudgetDatePicker(title: "Horizon end", selection: date(\.horizonEnd), day: input.horizonEnd)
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

        /// The envelopes, the Check group, the failures, and, for a saved budget, the last destructive group.
        @ViewBuilder private var draftSections: some View {
            NativeBudgetEnvelopeSection(
                envelopes: $input.envelopes, texts: $envelopeTexts, focused: $focused,
                typedFields: $typedFields, reasons: saveReasons.mapValues(\.row)
            )
            .disabled(busy || prepared != nil)
            if let warnings {
                NativeBudgetCheckGroup(warnings: warnings) { rule in
                    if let envelope = input.envelopes.first(where: { $0.ruleID == rule }) {
                        focused = NativeBudgetEnvelopeSection.fieldID(envelope.categoryID)
                    }
                }
            }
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
            if input.original != nil {
                NativeBudgetRemoveSection(
                    budgetID: input.budgetID, original: input.original, locked: $removeLocked
                ) {
                    Task {
                        _ = await recovery?.discard()
                        dismiss()
                    }
                }
                .disabled(busy || prepared != nil)
            }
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
                reason: saveReason, done: { focused = nil }, save: save)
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
                if input.envelopes.isEmpty {
                    moneyField("Limit", text: $limitText, identifier: "native.budget.limit")
                } else {
                    envelopeTotal
                }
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

    }

    extension NativeBudgetForm {
        private var texts: NativeBudgetFormAmounts.Texts {
            .init(limit: limitText, cap: capText, envelopes: envelopeTexts)
        }

        private var amounts: NativeBudgetAmounts? {
            NativeBudgetFormAmounts.save(input, texts: texts, locale: inputLocale, minimums: minimums)
        }

        /// The lowest envelope limits that the confirmed limit moves of the retained periods need.
        private var minimums: [EntityID<BudgetRule>: Money] {
            (try? NativeBudgetPreparation.envelopeMinimums(checkInput)) ?? [:]
        }

        private var saveReasons: [EntityID<BudgetRule>: NativeBudgetFormAmounts.ReasonText] {
            NativeBudgetFormAmounts.reasonTexts(
                checkInput, texts: texts, locale: inputLocale, minimums: minimums,
                categories: ledger.book?.catalog.categories ?? [], display: displayLocale, hidden: hidden)
        }

        /// The first Save hint in envelope order, read on a grey Save.
        private var saveReason: String? { NativeBudgetFormAmounts.first(saveReasons, in: input) }

        private var rawContent: NativePlanningDraftContent? {
            var value = input; value.cycle = cycleUnit.cycle(interval)
            return .budget(value, limitText: limitText, capText: capText, envelopeTexts: envelopeTexts)
        }

        private var checkInput: NativeBudgetInput {
            var value = input; value.cycle = cycleUnit.cycle(interval)
            return value
        }

        private var checkAmounts: NativeBudgetAmounts? {
            NativeBudgetFormAmounts.check(input, texts: texts, locale: inputLocale)
        }

        /// The read-only sum of the envelope limits, which replaces the one Limit field.
        private var envelopeTotal: some View {
            LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else if let total = NativeBudgetFormAmounts.total(input, texts: texts, locale: inputLocale) {
                    Text(verbatim: Localizer(locale: inputLocale).money(total)).monospacedDigit()
                } else {
                    Text.shell("Unavailable")
                }
            } label: {
                Text.shell("Budget limit")
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.budget.limit.total")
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
                    guard model.saved else { return }
                    await recovery.finishAccepted()
                }
            } catch { invalid = true }
        }

        private func moneyField(_ title: LocalizedStringKey, text: Binding<String>, identifier: String) -> some View {
            NativeBudgetMoneyField(
                label: Text.shell(title), text: text, identifier: identifier, focused: $focused,
                typedFields: $typedFields)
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
