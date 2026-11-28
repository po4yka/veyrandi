#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeCashBudgetProposalForm: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(NativeBudgetUndoNotice.self) private var notice: NativeBudgetUndoNotice?
        @Environment(\.nativePalette) private var palette
        @Environment(\.amountsHidden) private var hidden
        @State private var input: NativeCashBudgetProposalInput
        @State private var submission: NativeCashBudgetReviewSubmission?
        @State private var invalid = false
        @State private var askDiscard = false
        @State private var recovery: NativePlanningDraftSession?
        private let restoring: NativePlanningDraft?
        private let inputLocale: Locale
        private var saved: Bool { submission?.saved == true || recovery?.saved == true }
        private var busy: Bool { submission?.isSubmitting == true || recovery?.busy == true }
        private var prepared: NativeCashBudgetReviewSubmission.Pending? { submission?.pending }
        private var failure: NativeLedgerSession.Failure? { submission?.failure }

        init(input: NativeCashBudgetProposalInput, locale: Locale, draft: NativePlanningDraft?) {
            _input = State(initialValue: input); inputLocale = locale; restoring = draft
        }

        private var rows: [NativeCashBudgetProposalRow]? {
            guard let read = ledger.financialRead else { return nil }
            do {
                return try NativeCashBudgetProposalPreparation.preview(input, read: read)
            } catch {
                NativeFailureLog.record("cash budget proposal preview", error)
                return nil
            }
        }
        private var run: FundingRun? {
            guard let read = ledger.financialRead else { return nil }
            do {
                return try NativeCashBudgetFunding.run(currency: input.currency, read: read, cutoff: input.cutoff)
            } catch {
                NativeFailureLog.record("cash budget proposal funding run", error)
                return nil
            }
        }
        private var canConfirm: Bool { rows?.contains { $0.suggested.isPositive } == true }

        var body: some View {
            NavigationStack {
                Group {
                    if saved {
                        LumenForm {
                            Section {
                                Text.shell("Funding assigned")
                                    .accessibilityIdentifier("native.budget.cash.proposal.saved")
                            }
                            Section {
                                Button {
                                    dismiss()
                                } label: {
                                    Text.shell("Done")
                                }
                                .accessibilityIdentifier("native.budget.cash.proposal.done")
                            }
                        }
                    } else if recovery == nil || (recovery?.busy == true && submission == nil) {
                        ProgressView()
                    } else {
                        editor
                    }
                }
                .navigationTitle(Text.shell("Fund envelopes"))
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
                    }
                }
            }
            .nativePlanningDraftLifecycle(
                recovery: $recovery, restoring: restoring, input: .cashProposal(input), locale: inputLocale
            )
            .interactiveDismissDisabled(!saved)
            .onChange(of: saved) { _, isSaved in if isSaved { notice?.clear() } }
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
                formContent
            }
            .accessibilityIdentifier("native.budget.cash.proposal.form")
            .safeAreaBar(edge: .bottom) {
                Button {
                    save()
                } label: {
                    Text.shell(prepared == nil ? "Assign proposed amounts" : "Retry original save")
                        .font(.headline.weight(.bold)).foregroundStyle(ShellTint.ink(for: palette))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .lumenPrimaryAction()
                .disabled(busy || ledger.isSaving || ledger.isLoading || (prepared == nil && !canConfirm))
                .accessibilityIdentifier("native.budget.cash.proposal.confirm").padding()
            }
        }

        @ViewBuilder private var formContent: some View {
            Section {
                money("Unassigned pool", run?.unassigned, identifier: "native.budget.cash.proposal.pool")
                if !hidden, let shortage = run?.shortage, shortage.isPositive {
                    money("Funding shortage", shortage, identifier: "native.budget.cash.proposal.shortage")
                }
                Toggle(isOn: $input.allowPartial) { Text.shell("Allow partial funding") }
                    .accessibilityIdentifier("native.budget.cash.proposal.partial")
            }
            .disabled(busy || prepared != nil)
            Section {
                if input.lines.isEmpty { Text.shell("No envelope needs funding") }
                ForEach(input.lines) { line in
                    Toggle(isOn: selection(line)) {
                        VStack(alignment: .leading) {
                            Text(
                                verbatim: NativePlanningOwnerLabel.text(
                                    line.source.target.name, kind: .budget, hidden: hidden, locale: inputLocale))
                            amount(line.requested).font(.caption)
                        }
                    }
                    .accessibilityIdentifier(
                        "native.budget.cash.proposal.line." + line.source.plan.budget.id.rawValue.uuidString)
                }
            }
            .disabled(busy || prepared != nil)
            if let rows, !rows.isEmpty {
                Section {
                    ForEach(rows) { row in
                        VStack(alignment: .leading) {
                            Text(
                                verbatim: NativePlanningOwnerLabel.text(
                                    row.line.source.target.name, kind: .budget, hidden: hidden,
                                    locale: inputLocale))
                            money("Proposed", row.suggested)
                            if !hidden, row.shortage.isPositive { money("Still needed", row.shortage) }
                        }
                    }
                }
            }
            NativePlanningDraftFailure(recovery: recovery)
            if invalid || failure != nil { failureSection }

        }

        private func selection(_ line: NativeCashBudgetProposalLine) -> Binding<Bool> {
            Binding(
                get: { input.selected.contains(line.id) },
                set: { isOn in
                    if isOn { input.selected.insert(line.id) } else { input.selected.remove(line.id) }
                })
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
            .accessibilityIdentifier("native.budget.cash.proposal.failure")
        }

        @ViewBuilder private func amount(_ value: Money) -> some View {
            if hidden {
                Text.shell("Amounts are hidden")
            } else {
                Text(verbatim: Localizer(locale: inputLocale).money(value)).monospacedDigit()
            }
        }

    }

    extension NativeCashBudgetProposalForm {
        private func money(_ title: LocalizedStringKey, _ value: Money?, identifier: String = "") -> some View {
            LabeledContent {
                if let value {
                    amount(value)
                } else {
                    Text.shell("Unavailable")
                }
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(identifier)
        }

        private func reviewAgain() async {
            guard let read = ledger.financialRead, let today = NativeFinancialDay.current(referenceDate),
                var fresh = freshInput(read: read, today: today)
            else { invalid = true; return }
            fresh.selected = input.selected.intersection(fresh.lines.map(\.id)); fresh.allowPartial = input.allowPartial
            if let submission, !(await submission.reviewAgain()) { return }
            guard await recovery?.discard() == true else { return }
            input = fresh; invalid = false
            let model = NativePlanningDraftSession(ledger: ledger)
            recovery = model
            await model.start(content: .cashProposal(fresh), locale: inputLocale)
        }

        private func freshInput(read: FinancialEngineRead, today: FinancialDate) -> NativeCashBudgetProposalInput? {
            do {
                return try NativeCashBudgetProposalInput(
                    currency: input.currency, read: read, cutoff: today,
                    timeZoneIdentifier: TimeZone.current.identifier)
            } catch {
                NativeFailureLog.record("cash budget proposal fresh review", error)
                return nil
            }
        }

        private var clock: Date { NativeFinancialDay.instant(referenceDate) }

        private func save() {
            guard !busy else { return }
            do {
                let model = submission ?? NativeCashBudgetReviewSubmission(ledger: ledger)
                guard model.ledger === ledger else { invalid = true; return }
                submission = model
                if prepared == nil {
                    guard let read = ledger.financialRead else { invalid = true; return }
                    let review = try NativeCashBudgetProposalPreparation.prepare(
                        input, read: read, deviceID: ledger.deviceID, at: clock)
                    guard model.prepare(.init(command: review.command, expectedBasis: review.expectedBasis)) else {
                        invalid = true; return
                    }
                }
                invalid = false
                Task {
                    guard let recovery, let review = model.pending else { invalid = true; return }
                    recovery.updateInput(.cashProposal(input))
                    guard await recovery.stage(review.command, expectedBasis: review.expectedBasis, at: clock) else {
                        invalid = true; return
                    }
                    await model.submit(at: clock)
                    if model.saved { await recovery.finishAccepted() }
                }
            } catch { invalid = true }
        }
    }

    struct CashBudgetProposalRoute: Identifiable {
        let input: NativeCashBudgetProposalInput
        var id: UUID { input.operationID }
    }
#endif
