#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCashBudgetMoveForm: View {
        @Environment(\.nativeOverviewReferenceDate) var referenceDate
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(\.dismiss) var dismiss
        @Environment(NativeBudgetUndoNotice.self) var notice: NativeBudgetUndoNotice?
        @Environment(\.nativePalette) var palette
        @Environment(\.amountsHidden) var hidden
        @State var input: NativeCashBudgetMoveInput
        @State var amountText = ""
        @State var typedAmount = false
        @State var submission: NativeCashBudgetReviewSubmission?
        @State var invalid = false
        @State var askDiscard = false
        @State var askProtected = false
        @FocusState var focused: Bool
        @State var recovery: NativePlanningDraftSession?
        let restoring: NativePlanningDraft?
        let inputLocale: Locale
        var saved: Bool { submission?.saved == true || recovery?.saved == true }
        var busy: Bool { submission?.isSubmitting == true || recovery?.busy == true }
        var prepared: NativeCashBudgetReviewSubmission.Pending? { submission?.pending }
        var failure: NativeLedgerSession.Failure? { submission?.failure }
        var currency: Currency { input.budget.plan.budget.definition.currency }

        init(input: NativeCashBudgetMoveInput, locale: Locale, draft: NativePlanningDraft?) {
            var value = input; value.confirmedProtectedRelease = false
            _input = State(initialValue: value); inputLocale = locale; restoring = draft
            if case .cashMove(_, let text) = draft?.content { _amountText = State(initialValue: text) }
        }

        var amount: Money? {
            LocalizedMoneyInput.money(amountText, currency: currency, locale: inputLocale)
        }
        var destinations: [NativeCashBudgetSource] {
            ledger.book.map { NativeCashBudgetMovePreparation.destinations(for: input, in: $0) } ?? []
        }
        var preview: NativeCashBudgetMovePreview? {
            guard let read = ledger.financialRead, let amount else { return nil }
            return NativeCashBudgetMovePreparation.previewIfAvailable(input, amount: amount, read: read)
        }
        var refused: Bool {
            guard let preview else { return true }
            return preview.breachesMinimumReserve || preview.backingShortage.isPositive
        }
        var rawContent: NativePlanningDraftContent? { .cashMove(input, amountText: amountText) }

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
            .alert(Text.shell("This money is protected"), isPresented: $askProtected) {
                Button(role: .destructive) {
                    input.confirmedProtectedRelease = true
                    save()
                } label: {
                    Text.shell("Move protected money")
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

        @ViewBuilder var stackContent: some View {
            Group {
                if saved {
                    LumenForm {
                        Section {
                            Text.shell("Money moved").accessibilityIdentifier("native.budget.cash.move.saved")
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
            .navigationTitle(Text.shell("Move money set aside"))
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

        var editor: some View {
            LumenForm {
                Section {
                    amountField
                    LabeledContent {
                        Text(verbatim: periodTitle(input.period.definition.dates)).foregroundStyle(Lumen.secondaryInk)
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
            .safeAreaBar(edge: .bottom) {
                Button {
                    confirm()
                } label: {
                    Text.shell(prepared == nil ? "Move money set aside" : "Retry original save")
                        .font(Font.allo(.body, weight: .medium)).foregroundStyle(ShellTint.ink(for: palette))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .lumenPrimaryAction()
                .disabled(busy || ledger.isSaving || ledger.isLoading || (prepared == nil && refused))
                .accessibilityIdentifier("native.budget.cash.move.confirm").padding()
            }
        }

        var amountField: some View {
            LabeledContent {
                TextField(
                    text: Binding(
                        get: { !hidden || (focused && typedAmount) ? amountText : "" },
                        set: { value in
                            guard !hidden || focused else { return }
                            typedAmount = true; amountText = value
                        })
                ) { Text.shell("Amount").foregroundStyle(Lumen.secondaryInk) }
                .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                .focused($focused).accessibilityIdentifier("native.budget.cash.move.amount")
            } label: {
                Text.shell("Amount")
            }
        }

    }

    extension NativeCashBudgetMoveForm {
        var destinationPicker: some View {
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

        var periodPicker: some View {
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

        var destinationPeriods: [BudgetPeriod] {
            (input.destinationBudget?.plan.periods ?? []).filter {
                $0.metadata.state.isActive && $0.id != input.period.id
            }
        }

    }

    extension NativeCashBudgetMoveForm {
        var failureSection: some View {
            Section {
                Text.shell(
                    failure == .unknownOutcome
                        ? "The save outcome is unknown. Retry the original command or check its outcome."
                        : "Check the amount you move and the amount left. Your entries remain available."
                )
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

        func confirm() {
            if prepared == nil, input.allocation.assignment.protected, !input.confirmedProtectedRelease {
                askProtected = true
            } else {
                save()
            }
        }

        func reviewAgain() async {
            guard let read = ledger.financialRead, let today = ledger.financialDay(referenceDate),
                let fresh = input.startingFreshReviewIfAvailable(
                    read: read, cutoff: today, timeZoneIdentifier: TimeZone.current.identifier)
            else { invalid = true; return }
            if let submission, !(await submission.reviewAgain()) { return }
            guard await recovery?.discard() == true else { return }
            input = fresh; invalid = false
            let model = NativePlanningDraftSession(ledger: ledger)
            recovery = model
            await model.start(content: .cashMove(fresh, amountText: amountText), locale: inputLocale)
        }

        var clock: Date { ledger.instant(referenceDate) }

        func save() {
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
