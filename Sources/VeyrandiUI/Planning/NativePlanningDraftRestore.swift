#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Relaunch resolves the original common review; a prepared command is never rebuilt from raw text.
    struct NativePlanningDraftRestore: View {
        let draft: NativePlanningDraft
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var recovery: NativePlanningDraftSession?
        @State private var askDiscard = false
        /// The failure of the last "Save reviewed changes", so a refused save does not look like no action.
        @State private var saveFailure: NativeLedgerSession.Failure?

        var body: some View {
            Group {
                if let recovery {
                    if recovery.saved {
                        reviewPage(recovery)
                    } else if recovery.review != nil || recovery.failure != nil {
                        reviewPage(recovery)
                    } else if let actual = recovery.draft, !recovery.busy {
                        // The form starts its own session for this draft, so it waits for the resume to end.
                        ownerForm(actual)
                    } else {
                        ProgressView()
                    }
                } else {
                    ProgressView()
                }
            }
            .task { await checkStatus() }
        }

        private func reviewPage(_ model: NativePlanningDraftSession) -> some View {
            NavigationStack {
                Form {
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
                        .disabled(model.busy || ledger.isSaving || ledger.isLoading)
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
                                at: NativeFinancialDay.instant(referenceDate))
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
                    .disabled(model.busy || ledger.isSaving || ledger.isLoading)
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
                Text.shell("Check save status")
            }
            .buttonStyle(.actionCapsule)
            .disabled(model.busy || ledger.isSaving || ledger.isLoading)
            if !model.saved {
                Button(role: .destructive) {
                    askDiscard = true
                } label: {
                    Text.shell("Discard changes")
                }
                .buttonStyle(.actionCapsule)
                .disabled(model.busy || ledger.isSaving || ledger.isLoading)
            }
        }

        @ViewBuilder private func ownerForm(_ value: NativePlanningDraft) -> some View {
            let locale = Locale(identifier: value.inputLocaleIdentifier)
            switch value.content {
            case .budget(let input, _, _, _): NativeBudgetForm(input: input, locale: locale, draft: value)
            case .cashBudget(let input, _, _): NativeCashBudgetForm(input: input, locale: locale, draft: value)
            case .goal(let input, _, _, _, _): NativeGoalForm(input: input, locale: locale, draft: value)
            case .goalAssignment(let input, _): NativeGoalAssignmentForm(input: input, locale: locale, draft: value)
            case .cashAssignment(let input, _):
                NativeCashBudgetAssignmentForm(input: input, locale: locale, draft: value)
            case .cashUse(let input, _): NativeCashBudgetUseForm(input: input, locale: locale, draft: value)
            case .cashProposal(let input): NativeCashBudgetProposalForm(input: input, locale: locale, draft: value)
            case .cashMove(let input, _): NativeCashBudgetMoveForm(input: input, locale: locale, draft: value)
            }
        }

        private func checkStatus() async {
            let model = NativePlanningDraftSession(ledger: ledger)
            recovery = model
            await model.resume(draft)
            if model.saved { await model.finishAccepted() }
        }
    }
#endif
