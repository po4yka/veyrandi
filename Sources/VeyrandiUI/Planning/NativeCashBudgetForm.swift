#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeCashBudgetForm: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.dismiss) private var dismiss
        @Environment(NativeBudgetUndoNotice.self) private var notice: NativeBudgetUndoNotice?
        @Environment(\.nativePalette) private var palette
        @Environment(\.amountsHidden) private var hidden
        @State private var input: NativeCashBudgetInput
        @State private var categoryKey: String?
        @State private var categoryName = ""
        @State private var anchorDate: Date
        @State private var horizonDate: Date
        @State private var cycleUnit: BudgetCycleUnit
        @State private var interval: Int
        @State private var dueDate: Date
        @State private var typedFields: Set<String> = []
        @State private var submission: NativeCashBudgetSubmission?
        @State private var invalid = false
        @State private var askDiscard = false
        @State private var nameDisplay = NativeRetainedNameInput()
        @FocusState private var focused: String?
        @State private var recovery: NativePlanningDraftSession?
        private let restoring: NativePlanningDraft?
        private let inputLocale: Locale
        private var saved: Bool { submission?.saved == true || recovery?.saved == true }
        private var busy: Bool { submission?.isSubmitting == true || recovery?.busy == true }
        private var prepared: NativeCashBudgetPrepared? { submission?.pending }
        private var failure: NativeLedgerSession.Failure? { submission?.failure }

        init(input: NativeCashBudgetInput, locale: Locale, draft: NativePlanningDraft?) {
            inputLocale = locale; restoring = draft
            _anchorDate = State(initialValue: NativeFinancialDay.display(input.anchor) ?? Date())
            _horizonDate = State(initialValue: NativeFinancialDay.display(input.horizonEnd) ?? Date())
            _dueDate = State(initialValue: input.rule.dueDate.flatMap(NativeFinancialDay.display) ?? Date())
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
            // A direct save and a save found by a status check both offer Undo on Planning.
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

        private var editor: some View {
            Form {
                Section {
                    Text(verbatim: shell.space.name)
                    TextField(text: nameText) { Text.shell("Name") }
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
                        TextField(text: $categoryName) { Text.shell("Category name") }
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
            .safeAreaInset(edge: .bottom) {
                Button {
                    save()
                } label: {
                    Text.shell(prepared == nil ? "Save" : "Retry original save")
                        .font(.headline.weight(.bold)).foregroundStyle(ShellTint.ink(for: palette))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .disabled(busy || ledger.isSaving || ledger.isLoading || (prepared == nil && !hasFields))
                .accessibilityIdentifier("native.budget.cash.save").padding().background(.background)
            }
        }

        private var categoryPicker: some View {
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
        private var scheduleFields: some View {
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
                DatePicker(selection: $anchorDate, displayedComponents: .date) { Text.shell("Anchor date") }
                    .accessibilityIdentifier("native.budget.cash.anchor")
                DatePicker(selection: $horizonDate, displayedComponents: .date) { Text.shell("Horizon end") }
                    .accessibilityIdentifier("native.budget.cash.horizon")
                Text.shell("Assignments reserve received cash without moving it.").font(.footnote).foregroundStyle(
                    .secondary)
            }
        }

        private var failureSection: some View {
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
        }
        private var completion: some View {
            Form {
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
        @ToolbarContentBuilder private var inputCompletion: some ToolbarContent {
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

        private var nameText: Binding<String> {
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

        private var currency: Binding<String?> {
            Binding(get: { input.currency?.code }, set: { input.currency = $0.flatMap { try? Currency(code: $0) } })
        }
        private var categories: [VeyrandiCore.Category] {
            ledger.book?.catalog.categories.filter { $0.metadata.state.isActive && $0.applicability != .income } ?? []
        }
        private var hasFields: Bool {
            input.currency != nil && !input.name.trimmingCharacters(in: .whitespaces).isEmpty
                && categoryKey != nil
                && (categoryKey != "new" || !categoryName.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        private func day(_ date: Date) -> FinancialDate? {
            let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
            guard let year = parts.year, let month = parts.month, let day = parts.day else { return nil }
            return try? .init(year: year, month: month, day: day)
        }
        private var rawContent: NativePlanningDraftContent? {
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

        /// The text of a saved amount. The shared input text has no grouping, so the parser reads it in each locale.
        private static func text(_ value: Money, _ locale: Locale) -> String {
            LocalizedMoneyInput.text(value, locale: locale)
        }
        /// Text in a field the chosen rule uses must read as money. An empty optional field means no value.
        private var ruleTextIsReadable: Bool {
            guard let currency = input.currency else { return true }
            var texts = [input.rule.targetText, input.rule.minimumText]
            if input.rule.kind == .fixed || input.rule.kind == .recurring { texts.append(input.rule.contributionText) }
            return texts.allSatisfy {
                $0.isEmpty || (try? LocalizedMoneyInput.parse($0, currency: currency, locale: inputLocale)) != nil
            }
        }
        private func parsedRule(_ raw: NativeCashBudgetRule) -> NativeCashBudgetRule {
            var rule = raw
            func money(_ text: String) -> Money? {
                guard let currency = input.currency else { return nil }
                return try? LocalizedMoneyInput.parse(text, currency: currency, locale: inputLocale)
            }
            rule.target = money(rule.targetText)
            rule.minimumReserve = money(rule.minimumText)
            rule.contribution = rule.kind == .fixed || rule.kind == .recurring ? money(rule.contributionText) : nil
            rule.dueDate = rule.kind == .byDate ? day(dueDate) : nil
            return rule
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
                let model = submission ?? NativeCashBudgetSubmission(ledger: ledger)
                guard model.ledger === ledger else { invalid = true; return }
                submission = model
                if prepared == nil {
                    guard let read = ledger.financialRead, ruleTextIsReadable,
                        case .cashBudget(let value, _, _) = rawContent
                    else { invalid = true; return }
                    input = value
                    let review = try NativeCashBudgetPreparation.prepare(
                        input, read: read, deviceID: ledger.deviceID, at: Date())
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

    struct CashBudgetEditorRoute: Identifiable {
        let input: NativeCashBudgetInput
        var id: UUID { input.operationID }
    }
#endif
