#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeBudgetForm: View {
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(\.dismiss) var dismiss
        @Environment(\.amountsHidden) var hidden
        @Environment(\.locale) var displayLocale
        @Environment(\.verticalSizeClass) var verticalSizeClass
        @Environment(NativeBudgetUndoNotice.self) var notice: NativeBudgetUndoNotice?
        @State var input: NativeBudgetInput
        @State private var drafts = NativeCurrencyDraft<NativeBudgetFormAmounts.Texts> {
            $0.limit.isEmpty && $0.cap.isEmpty && $0.envelopes.values.allSatisfy(\.isEmpty)
        }
        @State var limitText: String
        @State var capText: String
        @State var envelopeTexts: [EntityID<BudgetRule>: String]
        @State var warnings: [NativeBudgetWarning]?
        @State var interval: Int
        @State var cycleUnit: BudgetCycleUnit
        @State var repeats: Bool
        @State var submission: NativePlanningSubmission<NativeBudgetPrepared>?
        @State var invalid = false
        @State var askDiscard = false
        @State private var initial: NativePlanningDraftContent?
        @State private var choosingEnvelope = false
        @State var nameDisplay = NativeRetainedNameInput()
        @FocusState var focused: String?
        @State var typedFields: Set<String> = []
        @State var recovery: NativePlanningDraftSession?
        @State var removeLocked = false
        let restoring: NativePlanningDraft?
        let inputLocale: Locale

        init(input: NativeBudgetInput, locale: Locale, draft: NativePlanningDraft?) {
            _input = State(initialValue: input); inputLocale = locale; restoring = draft
            func text(_ money: Money?) -> String {
                money.map { LocalizedMoneyInput.text($0, locale: locale) } ?? ""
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
            _repeats = State(initialValue: input.original == nil || !input.isSingleCycle)
            if case .budget(_, let limit, let cap, let envelopes) = draft?.content {
                _limitText = State(initialValue: limit); _capText = State(initialValue: cap)
                _envelopeTexts = State(initialValue: envelopes)
            }
        }

        private var edited: Bool {
            restoring != nil || prepared != nil || recovery?.review != nil || initial != rawContent
        }

        var body: some View {
            NavigationStack {
                Group {
                    if saved {
                        NativeBudgetCompletion(
                            budgetID: input.budgetID, operationID: input.operationID, inputLocale: inputLocale
                        ) { dismiss() }
                    } else {
                        editor
                    }
                }
                .lumenSheetTitle(input.original == nil ? "New budget" : "Edit budget")
                .modifier(
                    NativeBudgetEnvelopeChooser(
                        choosing: $choosingEnvelope, envelopes: $input.envelopes, texts: $envelopeTexts,
                        focused: $focused)
                )
                .toolbar {
                    if !saved {
                        NativePlanningPauseAction(recovery: recovery, busy: busy || removeLocked) { dismiss() }
                        cancelAction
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
            .onAppear { if initial == nil { initial = rawContent } }
            .interactiveDismissDisabled(!saved && (edited || busy || removeLocked || recovery == nil))
            .onDisappear {
                if !saved, !edited, let recovery, recovery.draft != nil {
                    Task { await recovery.discard() }
                }
            }
            .onChange(of: hidden) { _, _ in
                focused = nil; nameDisplay.reset()
            }
            .onChange(of: focused) { _, _ in clearPrivateInputPermission() }
            .onChange(of: saved) { _, isSaved in
                guard isSaved else { return }
                notice?.postSave(original: input.original, budgetID: input.budgetID, read: ledger.financialRead)
            }
            .confirmationDialog(Text.shell("Discard these changes?"), isPresented: $askDiscard) {
                Button(role: .destructive) {
                    Task { await discard() }
                } label: {
                    Text.shell("Discard changes")
                }
                Button(role: .cancel) {
                } label: {
                    Text.shell("Keep editing")
                }
            }
        }

        private var cancelAction: some ToolbarContent {
            ToolbarItem(placement: .cancellationAction) {
                Button {
                    if edited { askDiscard = true } else { Task { await discard() } }
                } label: {
                    Text.shell("Cancel")
                }
                .disabled(busy || failure == .unknownOutcome || removeLocked)
            }
        }

        var editor: some View {
            ScrollViewReader { proxy in
                LumenForm {
                    identitySection
                    scheduleSection
                    draftSections
                }
                .accessibilityIdentifier("native.budget.form")
                .budgetCheck($warnings, input: checkInput, amounts: checkAmounts)
                .lumenDock {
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
        private func discard() async {
            if let submission, !(await submission.reviewAgain()) { return }
            guard await recovery?.discard() == true else { return }
            dismiss()
        }

        func effectiveCycle(_ value: NativeBudgetInput) -> BudgetCycle {
            repeats ? cycleUnit.cycle(interval) : value.singleCycle
        }

        var scheduleSection: some View {
            Section {
                NativeBudgetCycleFields(
                    repeats: $repeats, unit: $cycleUnit, interval: $interval, anchor: date(\.anchor),
                    horizonEnd: date(\.horizonEnd), input: input)
                rolloverFields
                if !hidden, let amounts, !amounts.limit.isNegative {
                    NativePlanningProjection(draft: .budget(checkInput, amounts))
                }
            }
            .disabled(busy || prepared != nil)
        }

        @ViewBuilder var rolloverFields: some View {
            LumenPicker(selection: $input.rollover) {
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

        @ViewBuilder var draftSections: some View {
            NativeBudgetEnvelopeSection(
                envelopes: $input.envelopes, texts: $envelopeTexts, focused: $focused,
                typedFields: $typedFields, reasons: saveReasons.mapValues(\.row), choosing: $choosingEnvelope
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
                            : "Check the budget fields and the current data. Your entries remain available.")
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
        var usesCompactInputActions: Bool { verticalSizeClass == .compact && focused != nil }

        var saveUnavailable: Bool {
            busy || ledger.isSaving || ledger.isLoading || (prepared == nil && amounts == nil)
        }

        var inputDoneAction: some View {
            Button {
                focused = nil
            } label: {
                Text.shell("Done").fixedSize(horizontal: true, vertical: false)
                    .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("native.budget.inputDone")
        }

        var footer: some View {
            NativeBudgetInputFooter(
                showDone: focused != nil, retrying: prepared != nil, saveUnavailable: saveUnavailable,
                reason: saveReason, done: { focused = nil }, save: save)
        }

        private func chooseCurrency(_ code: String?) {
            let next = code.flatMap(Currency.init(supportedCode:))
            guard input.currency != next else { return }
            let values = drafts.change(
                from: input.currency, to: next, current: texts, empty: .init(limit: "", cap: "", envelopes: [:]))
            focused = nil
            clearPrivateInputPermission()
            limitText = values.limit
            capText = values.cap
            envelopeTexts = values.envelopes.filter { key, _ in input.envelopes.contains { $0.ruleID == key } }
            input.currency = next
        }

        var identitySection: some View {
            Section {
                Text.shell("A budget limits what you spend in each period.")
                    .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                TextField(text: nameText) { Text.shell("Name").foregroundStyle(Lumen.secondaryInk) }
                    .focused($focused, equals: "native.budget.name").accessibilityIdentifier("native.budget.name")
                    .id("native.budget.name")
                LumenPicker(
                    selection: Binding<String?>(
                        get: { input.currency?.code },
                        set: chooseCurrency)
                ) {
                    Text.shell("Choose currency").tag(Optional<String>.none)
                    NativeCurrencyOptions(identifier: "native.budget.currency")
                } label: {
                    Text.shell("Currency")
                }
                .accessibilityIdentifier("native.budget.currency")
                if input.envelopes.isEmpty {
                    moneyField("Limit", text: $limitText, identifier: "native.budget.limit")
                } else {
                    envelopeTotal
                }
            }
            .disabled(busy || prepared != nil)
        }

        var prepared: NativeBudgetPrepared? { submission?.pending }
        var saved: Bool { submission?.saved == true || recovery?.saved == true }
        var busy: Bool { submission?.isSubmitting == true || recovery?.busy != false }
        var failure: NativeLedgerSession.Failure? { submission?.failure }
        func clearPrivateInputPermission() {
            typedFields.removeAll()
            nameDisplay.reset()
        }

        var nameText: Binding<String> {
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

#endif
