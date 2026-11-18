#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// A move names both periods and both sides. A protected source asks once more before it saves.
    struct NativeCashBudgetMoveForm: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(NativeBudgetUndoNotice.self) private var notice: NativeBudgetUndoNotice?
        @Environment(\.nativePalette) private var palette
        @Environment(\.amountsHidden) private var hidden
        @State private var input: NativeCashBudgetMoveInput
        @State private var amountText = ""
        @State private var typedAmount = false
        @State private var submission: NativeCashBudgetReviewSubmission?
        @State private var invalid = false
        @State private var askDiscard = false
        @State private var askProtected = false
        @FocusState private var focused: Bool
        @State private var recovery: NativePlanningDraftSession?
        private let restoring: NativePlanningDraft?
        private let inputLocale: Locale
        private var saved: Bool { submission?.saved == true || recovery?.saved == true }
        private var busy: Bool { submission?.isSubmitting == true || recovery?.busy == true }
        private var prepared: NativeCashBudgetReviewSubmission.Pending? { submission?.pending }
        private var failure: NativeLedgerSession.Failure? { submission?.failure }
        private var currency: Currency { input.budget.plan.budget.definition.currency }

        init(input: NativeCashBudgetMoveInput, locale: Locale, draft: NativePlanningDraft?) {
            var value = input; value.confirmedProtectedRelease = false
            _input = State(initialValue: value); inputLocale = locale; restoring = draft
            if case .cashMove(_, let text) = draft?.content { _amountText = State(initialValue: text) }
        }

        private var amount: Money? {
            try? LocalizedMoneyInput.parse(amountText, currency: currency, locale: inputLocale)
        }
        private var destinations: [NativeCashBudgetSource] {
            ledger.book.map { NativeCashBudgetMovePreparation.destinations(for: input, in: $0) } ?? []
        }
        private var preview: NativeCashBudgetMovePreview? {
            guard let read = ledger.financialRead, let amount else { return nil }
            return try? NativeCashBudgetMovePreparation.preview(input, amount: amount, read: read)
        }
        private var refused: Bool {
            guard let preview else { return true }
            return preview.breachesMinimumReserve || preview.backingShortage.isPositive
        }
        private var rawContent: NativePlanningDraftContent? { .cashMove(input, amountText: amountText) }

        var body: some View {
            NavigationStack {
                stackContent
            }
            .nativePlanningDraftLifecycle(
                recovery: $recovery, restoring: restoring, input: rawContent, locale: inputLocale
            )
            .interactiveDismissDisabled(!saved)
            .onChange(of: saved) { _, isSaved in if isSaved { notice?.clear() } }
            .onChange(of: focused) { _, _ in typedAmount = false }
            .onChange(of: amountText) { _, _ in input.confirmedProtectedRelease = false }
            .onChange(of: input.destinationPeriod) { _, _ in input.confirmedProtectedRelease = false }
            .onChange(of: hidden) { _, _ in
                focused = false; typedAmount = false
            }
            .alert(Text.shell("This funding is protected"), isPresented: $askProtected) {
                Button(role: .destructive) {
                    input.confirmedProtectedRelease = true
                    save()
                } label: {
                    Text.shell("Move protected funding")
                }
                Button(role: .cancel) {
                } label: {
                    Text.shell("Keep editing")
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

        @ViewBuilder private var stackContent: some View {
            Group {
                if saved {
                    Form {
                        Section {
                            Text.shell("Funding moved").accessibilityIdentifier("native.budget.cash.move.saved")
                        }
                        Section {
                            Button {
                                dismiss()
                            } label: {
                                Text.shell("Done")
                            }
                            .accessibilityIdentifier("native.budget.cash.move.done")
                        }
                    }
                } else if recovery == nil || (recovery?.busy == true && submission == nil) {
                    ProgressView()
                } else {
                    editor
                }
            }
            .navigationTitle(Text.shell("Move assigned money"))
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
                            .accessibilityIdentifier("native.budget.cash.move.inputDone")
                        }
                    }
                }
            }

        }

        private var editor: some View {
            Form {
                Section {
                    amountField
                    LabeledContent {
                        Text(verbatim: periodTitle(input.period.definition.dates))
                    } label: {
                        Text.shell("From period")
                    }
                    destinationPicker
                    periodPicker
                }
                .disabled(busy || prepared != nil)
                if let preview { previewSection(preview) }
                NativePlanningDraftFailure(recovery: recovery)
                if invalid || failure != nil { failureSection }
            }
            .accessibilityIdentifier("native.budget.cash.move.form")
            .safeAreaInset(edge: .bottom) {
                Button {
                    confirm()
                } label: {
                    Text.shell(prepared == nil ? "Move assigned money" : "Retry original save")
                        .font(.headline.weight(.bold)).foregroundStyle(ShellTint.ink(for: palette))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .disabled(busy || ledger.isSaving || ledger.isLoading || (prepared == nil && refused))
                .accessibilityIdentifier("native.budget.cash.move.confirm").padding().background(.background)
            }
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
                ) { Text.shell("Amount") }
                .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                .focused($focused).accessibilityIdentifier("native.budget.cash.move.amount")
            } label: {
                Text.shell("Amount")
            }
        }

    }

    extension NativeCashBudgetMoveForm {
        private var destinationPicker: some View {
            Picker(
                selection: Binding(
                    get: { input.destinationBudget?.plan.budget.id },
                    set: { id in
                        input.destinationBudget = destinations.first { $0.plan.budget.id == id }
                        input.destinationPeriod = nil
                    })
            ) {
                Text.shell("Choose envelope").tag(Optional<EntityID<Budget>>.none)
                ForEach(destinations, id: \.plan.budget.id) { source in
                    Text(
                        verbatim: NativePlanningOwnerLabel.text(
                            source.target.name, kind: .budget, hidden: hidden, locale: inputLocale)
                    ).tag(Optional(source.plan.budget.id))
                }
            } label: {
                Text.shell("To envelope")
            }
            .accessibilityIdentifier("native.budget.cash.move.destination")
        }

        private var periodPicker: some View {
            Picker(selection: $input.destinationPeriod) {
                Text.shell("Choose period").tag(Optional<BudgetPeriod>.none)
                ForEach(destinationPeriods, id: \.id) { period in
                    Text(verbatim: periodTitle(period.definition.dates)).tag(Optional(period))
                }
            } label: {
                Text.shell("To period")
            }
            .disabled(input.destinationBudget == nil)
            .accessibilityIdentifier("native.budget.cash.move.period")
        }

        private var destinationPeriods: [BudgetPeriod] {
            (input.destinationBudget?.plan.periods ?? []).filter {
                $0.metadata.state.isActive && $0.id != input.period.id
            }
        }

    }

    extension NativeCashBudgetMoveForm {
        @ViewBuilder private func previewSection(_ value: NativeCashBudgetMovePreview) -> some View {
            Section {
                beforeAfter("From envelope", value.sourceBefore, value.sourceAfter)
                beforeAfter("To envelope", value.destinationBefore, value.destinationAfter)
                // Hidden mode masks status comparisons, so these rows do not appear there.
                if !hidden {
                    if let shortfall = value.newShortfall { money("New target shortfall", shortfall) }
                    if value.breachesMinimumReserve { Text.shell("This move goes below the minimum reserve.") }
                    if value.backingShortage.isPositive {
                        money(
                            "Funding shortage", value.backingShortage,
                            identifier: "native.budget.cash.move.shortage")
                    }
                }
            }
        }

        private func beforeAfter(_ title: LocalizedStringKey, _ before: Money, _ after: Money) -> some View {
            LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else {
                    let format = Localizer(locale: inputLocale)
                    Text(verbatim: format.money(before) + " → " + format.money(after)).monospacedDigit()
                }
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine)
        }

        private func money(_ title: LocalizedStringKey, _ value: Money, identifier: String = "") -> some View {
            LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else {
                    Text(verbatim: Localizer(locale: inputLocale).money(value)).monospacedDigit()
                }
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(identifier)
        }

        private func periodTitle(_ range: FinancialDateRange) -> String {
            guard let start = NativeFinancialDay.display(range.start), let end = NativeFinancialDay.display(range.end)
            else { return "" }
            return start.formatted(.dateTime.locale(inputLocale).year().month().day()) + " – "
                + end.formatted(.dateTime.locale(inputLocale).year().month().day())
        }

        private var failureSection: some View {
            Section {
                Text.shell(
                    failure == .unknownOutcome
                        ? "The save outcome is unknown. Retry the original command or check its outcome."
                        : "Check the funding use and current backing. Your entries remain available.")
                if failure != .unknownOutcome {
                    Button {
                        Task { await reviewAgain() }
                    } label: {
                        Text.shell("Review changes")
                    }
                    .buttonStyle(.actionCapsule)
                }
            }
            .accessibilityIdentifier("native.budget.cash.move.failure")
        }

        private func confirm() {
            if prepared == nil, input.allocation.assignment.protected, !input.confirmedProtectedRelease {
                askProtected = true
            } else {
                save()
            }
        }

        private func reviewAgain() async {
            // A new review takes the current financial day: Core refuses a move whose review day is not today,
            // so a draft resumed on a later day could never save with its stored day.
            guard let today = NativeFinancialDay.current(referenceDate),
                let fresh = try? NativeCashBudgetMoveInput(
                    restoringUseID: input.useID, destinationAllocationID: input.destinationAllocationID,
                    operationID: UUID(), budget: input.budget, period: input.period, allocation: input.allocation,
                    cutoff: today, timeZoneIdentifier: TimeZone.current.identifier,
                    destinationBudget: input.destinationBudget, destinationPeriod: input.destinationPeriod,
                    confirmedProtectedRelease: false)
            else { invalid = true; return }
            if let submission, !(await submission.reviewAgain()) { return }
            guard await recovery?.discard() == true else { return }
            input = fresh; invalid = false
            let model = NativePlanningDraftSession(ledger: ledger)
            recovery = model
            await model.start(content: .cashMove(fresh, amountText: amountText), locale: inputLocale)
        }

        private var clock: Date { NativeFinancialDay.instant(referenceDate) }

        private func save() {
            guard !busy else { return }
            do {
                let model = submission ?? NativeCashBudgetReviewSubmission(ledger: ledger)
                guard model.ledger === ledger else { invalid = true; return }
                submission = model
                if prepared == nil {
                    guard let read = ledger.financialRead, let amount else { invalid = true; return }
                    let review = try NativeCashBudgetMovePreparation.prepare(
                        input, amount: amount, read: read, deviceID: ledger.deviceID, at: clock)
                    guard model.prepare(.init(command: review.command, expectedBasis: review.expectedBasis)) else {
                        invalid = true; return
                    }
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

    struct CashBudgetMoveRoute: Identifiable {
        let input: NativeCashBudgetMoveInput
        var id: UUID { input.operationID }
    }
#endif
