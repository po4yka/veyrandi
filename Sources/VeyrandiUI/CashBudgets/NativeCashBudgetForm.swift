#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCashBudgetForm: View {
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(\.dismiss) var dismiss
        @Environment(NativeBudgetUndoNotice.self) var notice: NativeBudgetUndoNotice?
        @Environment(\.nativePalette) var palette
        @Environment(\.amountsHidden) var hidden
        @State var input: NativeCashBudgetInput
        @State var categoryKey: String?
        @State var categoryName = ""
        @State var anchorDate: Date
        @State var horizonDate: Date
        @State var cycleUnit: BudgetCycleUnit
        @State var interval: Int
        @State var dueDate: Date
        @State var typedFields: Set<String> = []
        @State var submission: NativePlanningSubmission<NativeCashBudgetPrepared>?
        @State var invalid = false
        @State var askDiscard = false
        @State var nameDisplay = NativeRetainedNameInput()
        @FocusState var focused: String?
        @State var recovery: NativePlanningDraftSession?
        let restoring: NativePlanningDraft?
        let inputLocale: Locale
        var saved: Bool { submission?.saved == true || recovery?.saved == true }
        var busy: Bool { submission?.isSubmitting == true || recovery?.busy == true }
        var prepared: NativeCashBudgetPrepared? { submission?.pending }
        var failure: NativeLedgerSession.Failure? { submission?.failure }

        init(input: NativeCashBudgetInput, locale: Locale, draft: NativePlanningDraft?, now: Date) {
            inputLocale = locale; restoring = draft
            _anchorDate = State(initialValue: NativeFinancialDay.display(input.anchor) ?? now)
            _horizonDate = State(initialValue: NativeFinancialDay.display(input.horizonEnd) ?? now)
            _dueDate = State(initialValue: input.rule.dueDate.flatMap(NativeFinancialDay.display) ?? now)
            let cycle = BudgetCycleUnit.split(input.cycle)
            _cycleUnit = State(initialValue: cycle.0); _interval = State(initialValue: cycle.1)
            if case .existing(let category) = input.category {
                _categoryKey = State(initialValue: category.id.rawValue.uuidString)
            }
            var rule = input.rule
            if rule.targetText.isEmpty, let value = rule.target { rule.targetText = Self.text(value, locale) }
            if rule.contributionText.isEmpty, let value = rule.contribution {
                rule.contributionText = Self.text(value, locale)
            }
            if rule.minimumText.isEmpty, let value = rule.minimumReserve {
                rule.minimumText = Self.text(value, locale)
            }
            var seeded = input; seeded.rule = rule
            _input = State(initialValue: seeded)
            if case .cashBudget(_, let key, let name) = draft?.content {
                _categoryKey = State(initialValue: key); _categoryName = State(initialValue: name)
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
                .navigationTitle(Text.shell(input.original == nil ? "New cash budget" : "Edit cash budget"))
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
                        inputCompletion
                    }
                }
            }
            .nativePlanningDraftLifecycle(
                recovery: $recovery, restoring: restoring, input: rawContent, locale: inputLocale
            )
            .interactiveDismissDisabled(!saved)
            .onChange(of: saved) { _, isSaved in
                guard isSaved else { return }
                notice?.postSave(
                    original: input.original?.plan, originalTarget: input.original?.target, budgetID: input.budgetID,
                    read: ledger.financialRead)
            }
            .onChange(of: focused) { _, _ in nameDisplay.reset() }
            .onChange(of: hidden) { _, _ in
                focused = nil; nameDisplay.reset()
            }
            .onChange(of: input.currency) { _, _ in focused = nil }
            .onChange(of: categoryKey) { _, _ in focused = nil }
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

        var editor: some View {
            LumenForm {
                Section {
                    Text.shell("A cash budget sets money aside for one category before you spend it.")
                        .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    TextField(text: nameText) { Text.shell("Name").foregroundStyle(Lumen.secondaryInk) }
                        .focused($focused, equals: "name").accessibilityIdentifier("native.budget.cash.name")
                    Picker(selection: currency) {
                        Text.shell("Choose currency").tag(Optional<String>.none)
                        NativeCurrencyOptions(identifier: "native.budget.cash.currency")
                    } label: {
                        Text.shell("Currency")
                    }
                    .disabled(input.original != nil).accessibilityIdentifier("native.budget.cash.currency")
                    categoryPicker
                    if categoryKey == "new" {
                        TextField(text: $categoryName) {
                            Text.shell("Category name").foregroundStyle(Lumen.secondaryInk)
                        }
                        .focused($focused, equals: "category").accessibilityIdentifier(
                            "native.budget.cash.categoryName")
                    }
                    scheduleFields
                }.disabled(busy || prepared != nil)
                NativeCashBudgetRuleSection(
                    rule: $input.rule, dueDate: $dueDate, focused: $focused, typedFields: $typedFields
                ).disabled(busy || prepared != nil)
                NativePlanningDraftFailure(recovery: recovery)
                if invalid || failure != nil { failureSection }
            }
            .accessibilityIdentifier("native.budget.cash.form")
            .safeAreaBar(edge: .bottom) {
                Button {
                    save()
                } label: {
                    Text.shell(prepared == nil ? "Save" : "Retry original save")
                        .font(Font.allo(.body, weight: .medium)).foregroundStyle(ShellTint.ink(for: palette))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .lumenPrimaryAction()
                .disabled(busy || ledger.isSaving || ledger.isLoading || (prepared == nil && !hasFields))
                .accessibilityIdentifier("native.budget.cash.save").padding()
            }
        }

        var categoryPicker: some View {
            Picker(selection: $categoryKey) {
                Text.shell("Choose category").tag(Optional<String>.none)
                Text.shell("New category").tag(Optional("new"))
                    .accessibilityIdentifier("native.budget.cash.category.new")
                ForEach(categories, id: \.id) { category in
                    Text(verbatim: category.name).tag(Optional(category.id.rawValue.uuidString))
                }
            } label: {
                Text.shell("Category")
            }
            .accessibilityIdentifier("native.budget.cash.category")
        }

    }

    extension NativeCashBudgetForm {
        var scheduleFields: some View {
            Group {
                Picker(selection: $cycleUnit) {
                    ForEach(BudgetCycleUnit.allCases, id: \.self) { unit in
                        Text.shell(LocalizedStringKey(unit.rawValue)).tag(unit)
                    }
                } label: {
                    Text.shell("Repeat every")
                }
                Stepper(value: $interval, in: 1...1000) {
                    HStack {
                        Text.shell("Repeat every"); Text(interval, format: .number)
                    }
                }.accessibilityIdentifier("native.budget.cash.interval")
                DatePicker(selection: $anchorDate, displayedComponents: .date) { Text.shell("Start date") }
                    .accessibilityIdentifier("native.budget.cash.anchor")
                DatePicker(selection: $horizonDate, displayedComponents: .date) { Text.shell("Repeat until") }
                    .accessibilityIdentifier("native.budget.cash.horizon")
                Text.shell("No money moves between accounts.").font(Font.allo(.footnote)).foregroundStyle(
                    Lumen.secondaryInk)
            }
        }

        var failureSection: some View {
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
        }
        var completion: some View {
            LumenForm {
                Section { Text.shell("Cash budget saved").accessibilityIdentifier("native.budget.cash.saved") }
                Section {
                    Button {
                        dismiss()
                    } label: {
                        Text.shell("Done")
                    }.accessibilityIdentifier("native.budget.cash.done")
                }
            }
        }
    }

    extension NativeCashBudgetForm {
        @ToolbarContentBuilder var inputCompletion: some ToolbarContent {
            if focused != nil {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        focused = nil
                    } label: {
                        Text.shell("Done")
                    }
                    .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                    .accessibilityIdentifier("native.budget.cash.inputDone")
                }
            }
        }

        var nameText: Binding<String> {
            Binding(
                get: { nameDisplay.text(input.name, hidden: hidden, focused: focused == "name") },
                set: { value in
                    guard
                        let replacement = nameDisplay.replace(
                            value, hidden: hidden, focused: focused == "name")
                    else { return }
                    input.name = replacement
                })
        }

        var currency: Binding<String?> {
            Binding(get: { input.currency?.code }, set: { input.currency = $0.flatMap(Currency.init(supportedCode:)) })
        }
        var categories: [VeyrandiCore.Category] {
            ledger.book?.catalog.categories.filter { $0.metadata.state.isActive && $0.applicability != .income } ?? []
        }
        var hasFields: Bool {
            input.currency != nil && !input.name.trimmingCharacters(in: .whitespaces).isEmpty
                && categoryKey != nil
                && (categoryKey != "new" || !categoryName.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        func day(_ date: Date) -> FinancialDate? {
            let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
            guard let year = parts.year, let month = parts.month, let day = parts.day else { return nil }
            return FinancialDate.ifValid(year: year, month: month, day: day)
        }
        var rawContent: NativePlanningDraftContent? {
            guard let anchor = day(anchorDate), let end = day(horizonDate) else { return nil }
            var value = input; value.anchor = anchor; value.horizonEnd = end; value.cycle = cycleUnit.cycle(interval)
            value.rule = parsedRule(value.rule)
            if categoryKey == "new" {
                value.category = .named(categoryName)
            } else if let category = categories.first(where: { $0.id.rawValue.uuidString == categoryKey }) {
                value.category = .existing(category)
            } else {
                value.category = nil
            }
            return .cashBudget(value, categoryKey: categoryKey, categoryName: categoryName)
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
                let model = submission ?? NativePlanningSubmission<NativeCashBudgetPrepared>(ledger: ledger)
                guard model.ledger === ledger else { invalid = true; return }
                submission = model
                if prepared == nil {
                    guard let read = ledger.financialRead, ruleTextIsReadable,
                        case .cashBudget(let value, _, _) = rawContent
                    else { invalid = true; return }
                    input = value
                    let review = try NativeCashBudgetPreparation.prepare(
                        input, read: read, deviceID: ledger.deviceID, at: ledger.now())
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

    struct CashBudgetEditorRoute: Identifiable {
        let input: NativeCashBudgetInput
        var id: UUID { input.operationID }
    }
#endif
