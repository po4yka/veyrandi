#if os(iOS)
    import Foundation
    import Observation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// One record save. A retry sends the exact prepared command, so it cannot add a second record.
    @MainActor @Observable
    final class NativeRecordCommit {
        private(set) var failure: NativeLedgerSession.Failure?
        private(set) var rejected = false
        private(set) var saving = false
        /// While the outcome is unknown, only Retry of the original operation can go on.
        var locked: Bool { saving || failure == .unknownOutcome }
        private var pending: (command: LedgerCommand, basis: CalculationReadBasis, instant: Date)?

        /// `prepare` returns `nil` when nothing changes, which counts as done.
        func submit(
            ledger: NativeLedgerSession, prepare: (FinancialEngineRead, Date, UUID) throws -> LedgerCommand?
        ) async -> Bool {
            guard !saving else { return false }
            guard failure != .unknownOutcome else { return await retry(ledger: ledger) }
            pending = nil
            failure = nil
            rejected = false
            guard let read = ledger.financialRead else {
                failure = .conflict
                return false
            }
            let instant = Date()
            do {
                guard let command = try prepare(read, instant, UUID()) else { return true }
                pending = (command, read.basis, instant)
            } catch {
                rejected = true
                return false
            }
            return await retry(ledger: ledger)
        }

        /// A later edit replaces a failed save, so Retry cannot send the older input. An unknown outcome stays.
        func inputChanged() {
            guard failure != .unknownOutcome, !saving else { return }
            pending = nil
            failure = nil
            rejected = false
        }

        func retry(ledger: NativeLedgerSession) async -> Bool {
            guard let pending, !saving else { return false }
            saving = true
            defer { saving = false }
            let accepted = await ledger.commit(pending.command, expectedBasis: pending.basis, at: pending.instant)
            // A save that the busy ledger refused changed nothing; it still needs a visible outcome.
            failure = accepted ? nil : ledger.failure ?? .save
            return accepted
        }
    }

    /// The save outcome of a record form: what happened and a Retry when one can help.
    struct NativeRecordCommitFailure: View {
        let commit: NativeRecordCommit
        let retry: () -> Void

        var body: some View {
            if let failure = commit.failure {
                Section {
                    Text.shell("Could not save").fontWeight(.semibold)
                    switch failure {
                    case .conflict:
                        Text.shell("The records changed. Close this review and check the current records.")
                    case .unknownOutcome:
                        Text.shell("The outcome is unknown. Retry the original operation to check its receipt.")
                    case .open, .save:
                        Text.shell("Nothing was changed.")
                    }
                    if failure != .conflict {
                        Button(action: retry) { Text.shell("Retry") }
                            .disabled(commit.saving)
                            .accessibilityIdentifier("native.record.retry")
                    }
                }
                .accessibilityIdentifier("native.record.saveFailure")
            }
        }
    }

    /// The active categories that fit one record part.
    extension LedgerCatalog {
        func activeCategories(for purpose: ComponentPurpose) -> [VeyrandiCore.Category] {
            let direction: TransferDirection = purpose == .income ? .incoming : .outgoing
            return categories.filter {
                $0.metadata.state.isActive && $0.applicability.permits(purpose, direction: direction)
            }
        }
    }
#endif
