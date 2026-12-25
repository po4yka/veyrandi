#if os(iOS)
    import Foundation
    import Observation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    @MainActor @Observable
    final class NativeRecordCommit {
        private(set) var failure: NativeLedgerSession.Failure?
        private(set) var rejected = false
        private(set) var saving = false
        var locked: Bool { saving || failure == .unknownOutcome }
        private var pending: (command: LedgerCommand, basis: CalculationReadBasis, instant: Date)?
        private var refused: [(command: LedgerCommand, basis: CalculationReadBasis)] = []

        func submit(
            ledger: NativeLedgerSession, prepare: (FinancialEngineRead, Date, UUID) throws -> LedgerCommand?
        ) async -> Bool {
            guard !saving else { return false }
            guard failure != .unknownOutcome else { return await retry(ledger: ledger) }
            saving = true
            let earlierSaved = await releaseRefused(ledger: ledger)
            saving = false
            failure = nil
            rejected = false
            if earlierSaved { return true }
            guard let read = ledger.financialRead else {
                failure = .conflict
                return false
            }
            let instant = ledger.instant(nil)
            do {
                guard let command = try prepare(read, instant, UUID()) else { return true }
                pending = (command, read.basis, instant)
            } catch {
                rejected = true
                return false
            }
            return await retry(ledger: ledger)
        }

        func inputChanged() {
            guard failure != .unknownOutcome, !saving else { return }
            if let pending, failure != nil { refused.append((pending.command, pending.basis)) }
            pending = nil
            failure = nil
            rejected = false
        }

        func release(ledger: NativeLedgerSession) async {
            guard !saving, failure != .unknownOutcome else { return }
            _ = await releaseRefused(ledger: ledger)
        }

        private func releaseRefused(ledger: NativeLedgerSession) async -> Bool {
            var commands = refused
            if let pending, failure != nil { commands.append((pending.command, pending.basis)) }
            refused = []
            pending = nil
            var saved = false
            for item in commands {
                let outcome = await ledger.releaseUnsaved(item.command, expectedBasis: item.basis)
                if outcome == .saved { saved = true }
            }
            return saved
        }

        func retry(ledger: NativeLedgerSession) async -> Bool {
            guard let pending, !saving else { return false }
            saving = true
            defer { saving = false }
            let accepted = await ledger.commit(pending.command, expectedBasis: pending.basis, at: pending.instant)
            if accepted { self.pending = nil }
            failure = accepted ? nil : ledger.failure ?? .save
            return accepted
        }
    }

    struct NativeRecordCommitFailure: View {
        let commit: NativeRecordCommit
        let retry: () -> Void

        var body: some View {
            if let failure = commit.failure {
                Section {
                    Text.shell("Could not save").fontWeight(.medium)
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
                            .buttonStyle(.actionCapsule)
                            .disabled(commit.saving)
                            .accessibilityIdentifier("native.record.retry")
                    }
                }
                .accessibilityIdentifier("native.record.saveFailure")
            }
        }
    }

    extension LedgerCatalog {
        func activeCategories(for purpose: ComponentPurpose) -> [VeyrandiCore.Category] {
            let direction: TransferDirection = purpose == .income ? .incoming : .outgoing
            return categories.filter {
                $0.metadata.state.isActive && $0.applicability.permits(purpose, direction: direction)
            }
        }
    }
#endif
