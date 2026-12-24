#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativePlanningDraftRestore: View {
        let draft: NativePlanningDraft
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var recovery: NativePlanningDraftSession?
        @State private var askDiscard = false
        @State private var checking = false
        @State private var slow = false
        @State private var saveFailure: NativeLedgerSession.Failure?

        var body: some View {
            Group {
                if let recovery {
                    if let actual = recovery.draft, recovery.review == nil, recovery.failure == nil, !recovery.saved {
                        ownerForm(actual)
                    } else {
                        reviewPage(recovery)
                    }
                } else {
                    LumenForm { LumenWaitRows() }
                }
            }
            .task { await checkStatus() }
            .lumenSlow(checking, $slow)
        }

        private func reviewPage(_ model: NativePlanningDraftSession) -> some View {
            NavigationStack {
                LumenForm {
                    reviewFacts(model)
                    NativePlanningDraftFailure(recovery: model)
                    reviewActions(model)
                }
                .navigationTitle(Text.shell("Review changes"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Done")
                        }
                        .disabled(locked(model))
                    }
                }
            }
            .interactiveDismissDisabled(model.busy || ledger.isSaving)
            .confirmationDialog(Text.shell("Discard these changes?"), isPresented: $askDiscard) {
                Button(role: .destructive) {
                    Task { if await model.discard() { dismiss() } }
                } label: {
                    Text.shell("Discard changes")
                }
                Button(role: .cancel) {
                } label: {
                    Text.shell("Keep editing")
                }
            }
        }

        @ViewBuilder private func reviewFacts(_ model: NativePlanningDraftSession) -> some View {
            if model.saved {
                Text.shell("Changes saved").accessibilityIdentifier("native.planning.saved")
            } else if let review = model.review {
                NativeReviewedCommandContent(review: review)
                if ledger.financialRead?.basis == review.basis {
                    Button {
                        Task {
                            if await ledger.commit(
                                review.command, expectedBasis: review.basis,
                                at: ledger.instant(referenceDate))
                            {
                                saveFailure = nil
                                await model.finishAccepted()
                            } else {
                                saveFailure = ledger.failure ?? .save
                            }
                        }
                    } label: {
                        Text.shell("Save reviewed changes")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(locked(model))
                    .accessibilityIdentifier("native.planning.review.confirm")
                    if let saveFailure {
                        Text.shell(
                            saveFailure == .unknownOutcome
                                ? "The save outcome is unknown. Retry the original command or check its outcome."
                                : "Could not save"
                        )
                        .accessibilityIdentifier("native.planning.review.failure")
                    }
                } else {
                    Text.shell("The source changed. Open the item and review it again before saving.")
                }
            }
        }

        @ViewBuilder private func reviewActions(_ model: NativePlanningDraftSession) -> some View {
            Button {
                Task { await checkStatus() }
            } label: {
                Text.shell("Check save status").opacity(slow ? 0 : 1).overlay { if slow { LumenSpinner() } }
            }
            .buttonStyle(.actionCapsule)
            .disabled(locked(model))
            if !model.saved {
                Button(role: .destructive) {
                    askDiscard = true
                } label: {
                    Text.shell("Discard changes")
                }
                .buttonStyle(.actionCapsule)
                .disabled(locked(model))
            }
        }

        private func locked(_ model: NativePlanningDraftSession) -> Bool {
            checking || model.busy || ledger.isSaving || ledger.isLoading
        }

        @ViewBuilder private func ownerForm(_ value: NativePlanningDraft) -> some View {
            let locale = Locale(identifier: value.inputLocaleIdentifier)
            switch value.content {
            case .budget(let input, _, _, _): NativeBudgetForm(input: input, locale: locale, draft: value)
            case .cashBudget(let input, _, _):
                NativeCashBudgetForm(input: input, locale: locale, draft: value, now: ledger.now())
            case .goal(let input, _, _, _, _):
                NativeGoalForm(input: input, locale: locale, draft: value, now: ledger.now())
            case .goalAssignment(let input, _): NativeGoalAssignmentForm(input: input, locale: locale, draft: value)
            case .cashAssignment(let input, _):
                NativeCashBudgetAssignmentForm(input: input, locale: locale, draft: value)
            case .cashUse(let input, _): NativeCashBudgetUseForm(input: input, locale: locale, draft: value)
            case .cashProposal(let input): NativeCashBudgetProposalForm(input: input, locale: locale, draft: value)
            case .cashMove(let input, _): NativeCashBudgetMoveForm(input: input, locale: locale, draft: value)
            }
        }

        private func checkStatus() async {
            guard !checking else { return }
            checking = true
            defer { checking = false }
            let model = NativePlanningDraftSession(ledger: ledger)
            await model.resume(draft)
            if model.saved { await model.finishAccepted() }
            recovery = model
        }
    }
#endif
