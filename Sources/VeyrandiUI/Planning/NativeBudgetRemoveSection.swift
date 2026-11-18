#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The last destructive group of a budget page (DESIGN.md section 6). It asks first, archives the budget through
    /// one reviewed command, and posts the Undo notice. A retry sends the same command, so it cannot apply twice.
    /// While the save outcome is unknown, the page cannot close; the person retries or checks the save status.
    struct NativeBudgetRemoveSection: View {
        let budgetID: EntityID<Budget>
        /// The budget that an editor reviewed. A newer stored budget refuses the removal with "Review changed".
        var original: BudgetPlan?
        /// Set while the save outcome is unknown, so that an editor can block its own close actions.
        var locked: Binding<Bool> = .constant(false)
        var removed: () -> Void = {}
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(NativeBudgetUndoNotice.self) private var notice: NativeBudgetUndoNotice?
        @Environment(\.locale) private var locale
        @State private var asking = false
        @State private var submission: NativeBudgetSubmission?
        @State private var receipt: NativeBudgetUndo?
        @State private var problem: Problem?
        @State private var working = false

        private var unavailable: Bool { working || ledger.isSaving || ledger.isLoading || problem == .unknown }

        var body: some View {
            Section {
                Button(role: .destructive) {
                    asking = true
                } label: {
                    // The destructive role alone draws system red, 3.5:1 on a light row; the token meets the 4.5 floor.
                    Text.shell("Remove budget")
                        .foregroundStyle(
                            Color(unavailable ? "ShellSecondaryLabel" : "OverviewNegative", bundle: .module))
                }
                .disabled(unavailable)
                .accessibilityIdentifier("native.budget.remove").nativeWriteControl()
                // The dialog sits on the button: on a list section it does not present reliably.
                .confirmationDialog(
                    Text.shell("Remove this budget?"), isPresented: $asking, titleVisibility: .visible
                ) {
                    Button(role: .destructive) {
                        Task { await remove() }
                    } label: {
                        Text.shell("Remove budget")
                    }
                    .accessibilityIdentifier("native.budget.remove.confirm")
                    Button(role: .cancel) {
                    } label: {
                        Text.shell("Cancel")
                    }
                } message: {
                    Text.shell("Envelopes and limits are removed. Your records and categories stay.")
                }
                if let problem { failure(problem) }
            }
            .navigationBarBackButtonHidden(problem == .unknown)
            .interactiveDismissDisabled(problem == .unknown)
            .onChange(of: problem) { _, value in
                locked.wrappedValue = value == .unknown
                if let value { announce(value) }
            }
            // A page that leaves takes this section with it. A removal that failed or has an unknown outcome is
            // still kept as a reviewed command, which Unfinished changes can save later: settle it first.
            .onDisappear { settleOnLeave() }
        }

        private enum Problem: Hashable { case failed, reservedCash, changed, unknown }

        private func title(_ problem: Problem) -> LocalizedStringKey {
            problem == .changed ? "Review changed" : "Could not save"
        }

        private func message(_ problem: Problem) -> LocalizedStringKey {
            switch problem {
            case .failed: "Nothing was changed. Try again."
            case .reservedCash: "Release the reserved cash before you remove this budget."
            case .changed: "Check the budget fields and current source. Your entries remain available."
            case .unknown: "The save outcome is unknown. Retry the original command or check its outcome."
            }
        }

        @ViewBuilder private func failure(_ problem: Problem) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                Text.shell(title(problem)).font(.headline)
                Text.shell(message(problem))
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.budget.remove.failure")
            if problem == .failed || problem == .unknown {
                Button {
                    Task { await remove() }
                } label: {
                    Text.shell("Retry")
                }
                .disabled(working)
                .accessibilityIdentifier("native.budget.remove.retry")
            }
            if problem == .unknown {
                Button {
                    Task { await checkStatus() }
                } label: {
                    Text.shell("Check save status")
                }
                .disabled(working)
                .accessibilityIdentifier("native.budget.remove.status")
            }
        }

        private func announce(_ problem: Problem) {
            let localizer = Localizer(locale: locale)
            let words: [String.LocalizationValue] =
                switch problem {
                case .failed: ["Could not save", "Nothing was changed. Try again."]
                case .reservedCash: ["Could not save", "Release the reserved cash before you remove this budget."]
                case .changed:
                    ["Review changed", "Check the budget fields and current source. Your entries remain available."]
                case .unknown:
                    ["Could not save", "The save outcome is unknown. Retry the original command or check its outcome."]
                }
            AccessibilityNotification.Announcement(words.map { localizer($0) }.joined(separator: " ")).post()
        }

        private func remove() async {
            guard !working else { return }
            working = true
            defer { working = false }
            let model: NativeBudgetSubmission
            if let submission, submission.ledger === ledger, submission.pending != nil {
                model = submission
            } else {
                guard let read = ledger.financialRead else { problem = .failed; return }
                do {
                    let prepared = try NativeBudgetRemoval.prepareRemove(
                        budgetID: budgetID, original: original, read: read, deviceID: ledger.deviceID,
                        operationID: UUID(), at: Date())
                    model = NativeBudgetSubmission(ledger: ledger)
                    model.prepare(prepared.prepared)
                    submission = model; receipt = prepared.undo
                } catch NativeBudgetRemoval.Refusal.reservedCash {
                    problem = .reservedCash
                    return
                } catch NativeBudgetRemoval.Refusal.changed {
                    problem = .changed
                    return
                } catch {
                    problem = .failed
                    return
                }
            }
            await model.submit(at: Date())
            // A changed source makes the command stale: drop it, so that a retry reads the budget again.
            if !model.saved, model.failure == .conflict, await model.reviewAgain() { submission = nil }
            finish(model)
        }

        /// Settles an unknown outcome without a resend: a stored removal posts its Undo, a discarded one is a failure.
        private func checkStatus() async {
            guard !working, let model = submission else { return }
            working = true
            defer { working = false }
            if await model.reviewAgain() {
                submission = nil; problem = .failed
                return
            }
            finish(model)
        }

        private func finish(_ model: NativeBudgetSubmission) {
            guard model.saved, let receipt else {
                problem = model.failure == .unknownOutcome ? .unknown : .failed
                return
            }
            problem = nil; locked.wrappedValue = false
            notice?.post(receipt)
            removed()
        }

        /// The task keeps the session and the notice after the page closes, so a stored removal still posts its Undo.
        private func settleOnLeave() {
            guard let model = submission, model.pending != nil, !model.saved else { return }
            let notice = notice
            let receipt = receipt
            Task {
                if !(await model.reviewAgain()), model.saved, let receipt { notice?.post(receipt) }
            }
        }
    }

    extension View {
        /// A removal, on the page or in its editor, leaves no budget to show: the page returns to Planning, which
        /// holds the Undo notice.
        func leavesWhenRemoved(_ isActive: Bool?) -> some View { modifier(NativeBudgetRemovedExit(isActive: isActive)) }
    }

    private struct NativeBudgetRemovedExit: ViewModifier {
        let isActive: Bool?
        @Environment(\.dismiss) private var dismiss

        func body(content: Content) -> some View {
            content.onChange(of: isActive) { was, now in
                if was == true, now != true { dismiss() }
            }
        }
    }
#endif
