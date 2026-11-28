#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeCashBudgetAssignmentForm: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.dismiss) private var dismiss
        @Environment(NativeBudgetUndoNotice.self) private var notice: NativeBudgetUndoNotice?
        @Environment(\.nativePalette) private var palette
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var displayLocale
        @State private var input: NativeCashBudgetAssignmentInput
        @State private var amountText = ""
        @State private var sourceKey: String?
        @State private var submission: NativeCashBudgetAssignmentSubmission?
        @State private var invalid = false
        @State private var askDiscard = false
        @State private var typedAmount = false
        @FocusState private var focused: Bool
        @State private var recovery: NativePlanningDraftSession?
        private let restoring: NativePlanningDraft?
        private let inputLocale: Locale
        private var saved: Bool { submission?.saved == true || recovery?.saved == true }
        private var busy: Bool { submission?.isSubmitting == true || recovery?.busy == true }
        private var prepared: NativeCashBudgetAssignmentPrepared? { submission?.pending }
        private var failure: NativeLedgerSession.Failure? { submission?.failure }
        private var currency: Currency? { input.budget.plan.budget.definition.currency }

        init(input: NativeCashBudgetAssignmentInput, locale: Locale, draft: NativePlanningDraft?) {
            _input = State(initialValue: input); inputLocale = locale; restoring = draft
            if case .cashAssignment(_, let text) = draft?.content { _amountText = State(initialValue: text) }
            switch input.source {
            case .pool: _sourceKey = State(initialValue: "pool")
            case .accountUnit(let unit): _sourceKey = State(initialValue: unit.id.rawValue.uuidString)
            case .none: break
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
                .navigationTitle(Text.shell("Assign cash"))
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
                        if focused {
                            ToolbarItem(placement: .confirmationAction) {
                                Button {
                                    focused = false
                                } label: {
                                    Text.shell("Done")
                                }
                                .accessibilityIdentifier("native.budget.cash.assignment.inputDone")
                            }
                        }
                    }
                }
            }
            .nativePlanningDraftLifecycle(
                recovery: $recovery, restoring: restoring, input: rawContent, locale: inputLocale
            )
            .interactiveDismissDisabled(!saved)
            .onChange(of: saved) { _, isSaved in if isSaved { notice?.clear() } }
            .onChange(of: focused) { _, _ in typedAmount = false }
            .onChange(of: hidden) { _, _ in
                focused = false; typedAmount = false
            }
            .onChange(of: sourceKey) { _, key in
                focused = false
                if key == "pool" {
                    input.source = .pool
                } else if let key, let id = UUID(uuidString: key) {
                    input.source = .accountUnit(
                        .init(spaceID: input.budget.plan.budget.metadata.spaceID, id: .init(id)))
                } else {
                    input.source = nil
                }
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
            LumenForm {
                Section {
                    Text(verbatim: shell.space.name)
                    Text(
                        verbatim: NativePlanningOwnerLabel.text(
                            input.budget.target.name, kind: .budget, hidden: hidden, locale: displayLocale))
                    periodTerms
                    LabeledContent {
                        Text(verbatim: currency?.code ?? "").foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Currency")
                    }
                    sourcePicker
                    LabeledContent {
                        Text(verbatim: inputLocale.decimalSeparator ?? ".").foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Decimal separator")
                    }
                    amountField
                    LabeledContent {
                        if let date = NativeFinancialDay.display(input.cutoff) {
                            Text(verbatim: date.formatted(.dateTime.locale(inputLocale).year().month().day()))
                        } else {
                            Text.shell("Unavailable")
                        }
                    } label: {
                        Text.shell("Reviewed day")
                    }
                    LabeledContent {
                        Text(verbatim: input.timeZoneIdentifier).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Financial timezone")
                    }
                    Text.shell("Assignments reserve received cash without moving it.")
                        .font(.footnote).foregroundStyle(Lumen.secondaryInk)
                }.disabled(busy || prepared != nil)
                NativePlanningDraftFailure(recovery: recovery)
                if invalid || failure != nil { failureSection }
            }
            .accessibilityIdentifier("native.budget.cash.assignment.form")
            .safeAreaBar(edge: .bottom) {
                Button {
                    save()
                } label: {
                    Text.shell(prepared == nil ? "Save" : "Retry original save")
                        .font(.headline.weight(.bold)).foregroundStyle(ShellTint.ink(for: palette))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .lumenPrimaryAction()
                .disabled(busy || ledger.isSaving || ledger.isLoading || (prepared == nil && amount == nil))
                .accessibilityIdentifier("native.budget.cash.assignment.confirm").padding()
            }
        }

        private var sourcePicker: some View {
            Picker(selection: $sourceKey) {
                Text.shell("Choose funding source").tag(Optional<String>.none)
                Text.shell("Unassigned pool").tag(Optional("pool"))
                    .accessibilityIdentifier("native.budget.cash.assignment.source.pool")
                ForEach(eligibleUnits, id: \.id) { unit in
                    Text(verbatim: accountName(unit))
                        .tag(Optional(unit.id.rawValue.uuidString))
                        .accessibilityIdentifier("native.budget.cash.assignment.source." + unit.id.rawValue.uuidString)
                }
            } label: {
                Text.shell("Funding source")
            }
            .accessibilityIdentifier("native.budget.cash.assignment.source")
        }

        private var amountField: some View {
            LabeledContent {
                TextField(
                    text: Binding(
                        get: { !hidden || (focused && typedAmount) ? amountText : "" },
                        set: { value in
                            guard !hidden || focused else { return }
                            typedAmount = true; amountText = value
                        })
                ) { Text.shell("Assignment amount").foregroundStyle(Lumen.secondaryInk) }
                .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                .focused($focused).accessibilityIdentifier("native.budget.cash.assignment.amount")
            } label: {
                Text.shell("Assignment amount")
            }
        }

    }

    extension NativeCashBudgetAssignmentForm {
        private var failureSection: some View {
            Section {
                Text.shell(
                    failure == .unknownOutcome
                        ? "The save outcome is unknown. Retry the original command or check its outcome."
                        : "Check the cash assignment and current backing. Your entries remain available.")
                if prepared != nil || invalid, failure != .unknownOutcome {
                    Button {
                        Task { await reviewAgain() }
                    } label: {
                        Text.shell("Review changes")
                    }
                    .buttonStyle(.actionCapsule)
                }
            }
            .accessibilityIdentifier("native.budget.cash.assignment.failure")
        }

        private var completion: some View {
            LumenForm {
                Section {
                    Text.shell("Cash assigned").accessibilityIdentifier("native.budget.cash.assignment.saved")
                }
                Section {
                    Button {
                        dismiss()
                    } label: {
                        Text.shell("Done")
                    }
                    .accessibilityIdentifier("native.budget.cash.assignment.done")
                }
            }
        }

    }

    extension NativeCashBudgetAssignmentForm {
        private var periodTerms: some View {
            Group {
                LabeledContent {
                    Text(verbatim: input.budget.category.name).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Category")
                }
                periodDate("Start date", input.period.definition.dates.start)
                periodDate("End date", input.period.definition.dates.end)
            }
        }

        private func periodDate(_ title: LocalizedStringKey, _ day: FinancialDate) -> some View {
            LabeledContent {
                if let date = NativeFinancialDay.display(day) {
                    Text(verbatim: date.formatted(.dateTime.locale(inputLocale).year().month().day()))
                } else {
                    Text.shell("Unavailable")
                }
            } label: {
                Text.shell(title)
            }
        }

        private var eligibleUnits: [AccountUnit] {
            guard let book = ledger.book else { return [] }
            return book.units.filter { unit in
                unit.metadata.state.isActive && unit.currency == currency
                    && book.accounts.contains {
                        $0.id == unit.account.id && $0.metadata.state.isActive && $0.inclusion.liquidFunding
                    }
            }
        }
        private func accountName(_ unit: AccountUnit) -> String {
            guard let book = ledger.book else { return Localizer(locale: displayLocale)("Unavailable") }
            do {
                return try NativeAccountUnitLabel.text(
                    for: .init(spaceID: unit.metadata.spaceID, id: unit.id), in: book, hidden: hidden,
                    locale: displayLocale)
            } catch {
                NativeFailureLog.record("cash budget assignment account label", error)
                return Localizer(locale: displayLocale)("Unavailable")
            }
        }
        private var amount: Money? {
            guard let currency, input.source != nil else { return nil }
            return LocalizedMoneyInput.money(amountText, currency: currency, locale: inputLocale)
        }
        private var rawContent: NativePlanningDraftContent? { .cashAssignment(input, amountText: amountText) }

        private func reviewAgain() async {
            guard let day = NativeFinancialDay.current(referenceDate) else { invalid = true; return }
            let source = input.source
            guard let book = ledger.book,
                let plan = book.planning.budgets.first(where: { $0.budget.id == input.budget.plan.budget.id }),
                let targetRef = plan.fundingTarget,
                let target = book.planning.targets.first(where: { $0.id == targetRef.id }),
                let categoryRef = plan.rules.first?.selection.categories.first,
                let category = book.catalog.categories.first(where: { $0.id == categoryRef.id }),
                let owner = NativeCashBudgetSource.checked(plan: plan, target: target, category: category),
                let period = plan.periods.first(where: { $0.id == input.period.id })
            else { invalid = true; return }
            if let submission, !(await submission.reviewAgain()) { return }
            guard await recovery?.discard() == true else { return }
            if plan.budget.definition.currency != currency { amountText = ""; sourceKey = nil }
            input = .init(budget: owner, period: period, cutoff: day, timeZoneIdentifier: TimeZone.current.identifier)
            input.source = sourceKey == nil ? nil : source; invalid = false
            if let rawContent {
                let model = NativePlanningDraftSession(ledger: ledger)
                recovery = model
                await model.start(content: rawContent, locale: inputLocale)
            }
        }
        private var clock: Date { NativeFinancialDay.instant(referenceDate) }

        private func save() {
            guard !busy else { return }
            do {
                let model = submission ?? NativeCashBudgetAssignmentSubmission(ledger: ledger)
                guard model.ledger === ledger else { invalid = true; return }
                submission = model
                if prepared == nil {
                    guard let read = ledger.financialRead, let amount else { invalid = true; return }
                    let review = try NativeCashBudgetAssignmentPreparation.prepare(
                        input, amount: amount, read: read, deviceID: ledger.deviceID, at: clock)
                    guard model.prepare(review) else { invalid = true; return }
                }
                focused = false; invalid = false
                Task {
                    guard let recovery, let review = model.pending else { invalid = true; return }
                    if let rawContent { recovery.updateInput(rawContent) }
                    guard await recovery.stage(review.command, expectedBasis: review.expectedBasis, at: clock) else {
                        invalid = true; return
                    }
                    await model.submit(at: clock)
                    if model.saved { await recovery.finishAccepted() }
                }
            } catch { invalid = true }
        }
    }

    struct CashBudgetAssignmentRoute: Identifiable {
        let input: NativeCashBudgetAssignmentInput
        var id: UUID { input.operationID }
    }
#endif
