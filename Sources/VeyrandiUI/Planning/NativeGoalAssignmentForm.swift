#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeGoalAssignmentForm: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.dismiss) private var dismiss
        @Environment(\.verticalSizeClass) private var verticalSizeClass
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var displayLocale
        @State private var input: NativeGoalAssignmentInput
        @State private var amountText = ""
        @State private var sourceKey: String?
        @State private var submission: NativeGoalAssignmentSubmission?
        @State private var invalid = false
        @State private var askDiscard = false
        @State private var typedAmount = false
        @FocusState private var focused: Bool
        @State private var recovery: NativePlanningDraftSession?
        private let restoring: NativePlanningDraft?
        private let inputLocale: Locale
        private var saved: Bool { submission?.saved == true || recovery?.saved == true }
        private var busy: Bool { submission?.isSubmitting == true || recovery?.busy == true }
        private var prepared: NativeGoalAssignmentPrepared? { submission?.pending }
        private var failure: NativeLedgerSession.Failure? { submission?.failure }
        private var currency: Currency? { input.goal.target.definition.target?.currency }

        /// `amount` fills the amount field, as Move to goal does with the price of a skipped purchase.
        init(input: NativeGoalAssignmentInput, locale: Locale, draft: NativePlanningDraft?, amount: String? = nil) {
            _input = State(initialValue: input); inputLocale = locale; restoring = draft
            if let amount { _amountText = State(initialValue: amount) }
            if case .goalAssignment(_, let text) = draft?.content { _amountText = State(initialValue: text) }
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
                        if usesCompactInputActions { inputActions.toolbarContent }
                    }
                }
            }
            .nativePlanningDraftLifecycle(
                recovery: $recovery, restoring: restoring, input: rawContent, locale: inputLocale
            )
            .interactiveDismissDisabled(!saved)
            .onChange(of: focused) { _, _ in typedAmount = false }
            .onChange(of: hidden) { _, _ in
                focused = false; typedAmount = false
            }
            .onChange(of: input.source) { _, _ in if linkedAccount == nil { input.transferFrom = nil } }
            .onChange(of: sourceKey) { _, key in
                focused = false
                if key == "pool" {
                    input.source = .pool
                } else if let key, let id = UUID(uuidString: key) {
                    input.source = .accountUnit(.init(spaceID: input.goal.goal.metadata.spaceID, id: .init(id)))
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
            Form {
                Section {
                    Text(verbatim: shell.space.name)
                    Text(
                        verbatim: NativePlanningOwnerLabel.text(
                            input.goal.target.name, kind: .goal, hidden: hidden, locale: displayLocale))
                    LabeledContent {
                        Text(verbatim: currency?.code ?? "")
                    } label: {
                        Text.shell("Currency")
                    }
                    sourcePicker
                    if let linked = linkedAccount {
                        transferPicker(linked)
                    }
                    LabeledContent {
                        Text(verbatim: inputLocale.decimalSeparator ?? ".")
                    } label: {
                        Text.shell("Decimal separator")
                    }
                    amountField
                    Toggle(isOn: $input.protected) { Text.shell("Protect this money") }
                        .accessibilityIdentifier("native.goal.assignment.protected")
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
                        Text(verbatim: input.timeZoneIdentifier)
                    } label: {
                        Text.shell("Financial timezone")
                    }
                    Text.shell(
                        input.transferFrom == nil
                            ? "Assignments reserve received cash without moving it."
                            : "The amount moves into the savings account and is reserved for the goal."
                    )
                    .font(.footnote).foregroundStyle(.secondary)
                }.disabled(busy || prepared != nil)
                NativePlanningDraftFailure(recovery: recovery)
                if invalid || failure != nil { failureSection }
            }
            .accessibilityIdentifier("native.goal.assignment.form")
            .safeAreaInset(edge: .bottom) {
                if !usesCompactInputActions { inputActions }
            }
        }

        private var usesCompactInputActions: Bool { verticalSizeClass == .compact && focused }

        private var inputActions: NativeGoalInputActions {
            NativeGoalInputActions(
                focused: focused, retrying: prepared != nil,
                saveUnavailable: busy || ledger.isSaving || ledger.isLoading || (prepared == nil && amount == nil),
                identifier: "native.goal.assignment", done: { focused = false }, save: save)
        }

        private var sourcePicker: some View {
            Picker(selection: $sourceKey) {
                Text.shell("Choose funding source").tag(Optional<String>.none)
                Text.shell("Unassigned pool").tag(Optional("pool"))
                    .accessibilityIdentifier("native.goal.assignment.source.pool")
                ForEach(eligibleUnits, id: \.id) { unit in
                    Text(verbatim: accountName(unit))
                        .tag(Optional(unit.id.rawValue.uuidString))
                        .accessibilityIdentifier("native.goal.assignment.source." + unit.id.rawValue.uuidString)
                }
            } label: {
                Text.shell("Funding source")
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
            .accessibilityIdentifier("native.goal.assignment.source")
        }

        /// The linked savings account of the goal, when it is the chosen funding source.
        private var linkedAccount: EntityID<AccountUnit>? {
            guard let account = input.goal.goal.account, input.source == .accountUnit(account) else { return nil }
            return account.id
        }

        /// Another account that first moves the amount into the savings account, in the same save.
        private func transferPicker(_ linked: EntityID<AccountUnit>) -> some View {
            Picker(selection: $input.transferFrom) {
                Text.shell("Already in the savings account").tag(EntityID<AccountUnit>?.none)
                ForEach(eligibleUnits.filter { $0.id != linked }, id: \.id) { unit in
                    Text(verbatim: accountName(unit)).tag(Optional(unit.id))
                }
            } label: {
                Text.shell("Move from")
            }
            .frame(minHeight: 44)
            .accessibilityIdentifier("native.goal.assignment.transferFrom")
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
                ) { Text.shell("Assignment amount") }
                .keyboardType(.numbersAndPunctuation).autocorrectionDisabled().multilineTextAlignment(.trailing)
                .focused($focused).accessibilityIdentifier("native.goal.assignment.amount")
            } label: {
                Text.shell("Assignment amount")
            }
        }

    }

    extension NativeGoalAssignmentForm {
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
            .accessibilityIdentifier("native.goal.assignment.failure")
        }

        private var completion: some View {
            Form {
                Section { Text.shell("Cash assigned").accessibilityIdentifier("native.goal.assignment.saved") }
                Section {
                    Button {
                        dismiss()
                    } label: {
                        Text.shell("Done")
                    }
                    .accessibilityIdentifier("native.goal.assignment.done")
                }
            }
        }

    }

    extension NativeGoalAssignmentForm {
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
            return
                (try? NativeAccountUnitLabel.text(
                    for: .init(spaceID: unit.metadata.spaceID, id: unit.id), in: book, hidden: hidden,
                    locale: displayLocale))
                ?? Localizer(locale: displayLocale)("Unavailable")
        }
        private var amount: Money? {
            guard let currency, input.source != nil else { return nil }
            return try? LocalizedMoneyInput.parse(amountText, currency: currency, locale: inputLocale)
        }
        private var rawContent: NativePlanningDraftContent? { .goalAssignment(input, amountText: amountText) }

        private func reviewAgain() async {
            guard let day = NativeFinancialDay.current(referenceDate) else { invalid = true; return }
            guard let book = ledger.book,
                let goal = book.planning.goals.first(where: { $0.id == input.goal.goal.id }),
                let target = book.planning.targets.first(where: { $0.id == goal.target.id }),
                let owner = try? NativeGoalSource(goal: goal, target: target)
            else { invalid = true; return }
            let source = input.source
            let protected = input.protected, period = input.period, transferFrom = input.transferFrom
            if let submission, !(await submission.reviewAgain()) { return }
            guard await recovery?.discard() == true else { return }
            if owner.target.definition.target?.currency != currency { amountText = ""; sourceKey = nil }
            input = .init(goal: owner, cutoff: day, timeZoneIdentifier: TimeZone.current.identifier)
            input.source = sourceKey == nil ? nil : source; invalid = false
            input.protected = protected; input.period = period; input.transferFrom = transferFrom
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
                let model = submission ?? NativeGoalAssignmentSubmission(ledger: ledger)
                guard model.ledger === ledger else { invalid = true; return }
                submission = model
                if prepared == nil {
                    guard let read = ledger.financialRead, let amount else { invalid = true; return }
                    let review = try NativeGoalAssignmentPreparation.prepare(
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

    struct GoalAssignmentRoute: Identifiable {
        let input: NativeGoalAssignmentInput
        /// The amount text that the form starts with, for example a monthly suggestion.
        var amount: String?
        var id: UUID { input.operationID }
    }
#endif
