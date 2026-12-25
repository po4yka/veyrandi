#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeBudgetRemoveSection: View {
        let budgetID: EntityID<Budget>
        var original: BudgetPlan?
        var locked: Binding<Bool> = .constant(false)
        var removed: () -> Void = {}
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(NativeBudgetUndoNotice.self) private var notice: NativeBudgetUndoNotice?
        @Environment(\.locale) private var locale
        @State private var asking = false
        @State private var submission: NativePlanningSubmission<NativeBudgetPrepared>?
        @State private var receipt: NativeBudgetUndo?
        @State private var problem: Problem?
        @State private var working = false

        private var unavailable: Bool { working || ledger.isSaving || ledger.isLoading || problem == .unknown }

        var body: some View {
            Section {
                Button(role: .destructive) {
                    asking = true
                } label: {
                    Text.shell("Remove budget")
                        .foregroundStyle(
                            Color(unavailable ? "ShellSecondaryLabel" : "OverviewNegative", bundle: .presentation))
                }
                .disabled(unavailable)
                .accessibilityIdentifier("native.budget.remove").nativeWriteControl()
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
            .onDisappear { settleOnLeave() }
        }

        private enum Problem: Hashable { case failed, reservedCash, changed, unknown }

        private func title(_ problem: Problem) -> LocalizedStringKey {
            problem == .changed ? "Review changed" : "Could not save"
        }

        private func message(_ problem: Problem) -> LocalizedStringKey {
            switch problem {
            case .failed: "Nothing was changed. Try again."
            case .reservedCash: "Free up the money set aside before you remove this budget."
            case .changed: "Check the budget fields and the current data. Your entries remain available."
            case .unknown: "The save outcome is unknown. Retry the original command or check its outcome."
            }
        }

        @ViewBuilder private func failure(_ problem: Problem) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                Text.shell(title(problem)).font(Font.allo(.body, weight: .medium))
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
                .buttonStyle(.actionCapsule)
                .disabled(working)
                .accessibilityIdentifier("native.budget.remove.retry")
            }
            if problem == .unknown {
                Button {
                    Task { await checkStatus() }
                } label: {
                    Text.shell("Check save status")
                }
                .buttonStyle(.actionCapsule)
                .disabled(working)
                .accessibilityIdentifier("native.budget.remove.status")
            }
        }

        private func announce(_ problem: Problem) {
            let localizer = Localizer(locale: locale)
            let words: [String.LocalizationValue] =
                switch problem {
                case .failed: ["Could not save", "Nothing was changed. Try again."]
                case .reservedCash: ["Could not save", "Free up the money set aside before you remove this budget."]
                case .changed:
                    ["Review changed", "Check the budget fields and the current data. Your entries remain available."]
                case .unknown:
                    ["Could not save", "The save outcome is unknown. Retry the original command or check its outcome."]
                }
            AccessibilityNotification.Announcement(words.map { localizer($0) }.joined(separator: " ")).post()
        }

        private func remove() async {
            guard !working else { return }
            working = true
            defer { working = false }
            let model: NativePlanningSubmission<NativeBudgetPrepared>
            if let submission, submission.ledger === ledger, submission.pending != nil {
                model = submission
            } else {
                guard let read = ledger.financialRead else { problem = .failed; return }
                do {
                    let prepared = try NativeBudgetRemoval.prepareRemove(
                        budgetID: budgetID, original: original, read: read, deviceID: ledger.deviceID,
                        operationID: UUID(), at: ledger.now())
                    model = NativePlanningSubmission<NativeBudgetPrepared>(ledger: ledger)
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
            await model.submit(at: ledger.now())
            if !model.saved, model.failure == .conflict, await model.reviewAgain() { submission = nil }
            finish(model)
        }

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

        private func finish(_ model: NativePlanningSubmission<NativeBudgetPrepared>) {
            guard model.saved, let receipt else {
                problem = model.failure == .unknownOutcome ? .unknown : .failed
                return
            }
            problem = nil; locked.wrappedValue = false
            notice?.post(receipt)
            removed()
        }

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
