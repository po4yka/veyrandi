import Foundation
import Observation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

@MainActor @Observable
final class MacEntrySession {
    var recoveryFailed = false
    private let commands: NativeBookCommands
    private let deviceID: UUID
    private(set) var pendingEntry: NativeReviewedLedgerCommand?
    private(set) var retentionUnknown = false

    init(mount: MacBookStore.Mount, deviceID: UUID) {
        commands = mount.commands
        self.deviceID = deviceID
        pendingEntry = mount.pending
    }

    func recover(_ operation: UUID, in session: NativeLedgerSession) {
        pendingEntry = session.pendingReviews.first { $0.operationID == operation }
        retentionUnknown = pendingEntry == nil
    }

    func reloadPending(in read: FinancialEngineRead) async throws {
        guard retentionUnknown && pendingEntry == nil else { return }
        pendingEntry = try await commands.pendingEntry(in: read)
        retentionUnknown = false
    }

    func saveAccount(
        in read: FinancialEngineRead, terms: NativeAccountTerms, first: Bool
    ) async throws -> FinancialEngineRead {
        try await commit(read) { read, device, instant in
            guard read.ledger.accounts.isEmpty == first else { throw DomainValidationError.conflict }
            return try NativeAccountSetup().command(
                terms,
                spaceID: read.ledger.spaceID, deviceID: device, instant: instant)
        }
    }

    private func commit(
        _ read: FinancialEngineRead,
        _ makeCommand: (FinancialEngineRead, UUID, Date) throws -> LedgerCommand
    ) async throws -> FinancialEngineRead {
        guard pendingEntry == nil else {
            throw DomainValidationError.conflict
        }
        let instant = Date()
        let command = try makeCommand(read, deviceID, instant)
        let review = try NativeReviewedLedgerCommand(command: command, source: read, preparedAt: instant)
        return try await executeEntry(review, at: instant)
    }

    private func executeEntry(
        _ review: NativeReviewedLedgerCommand, at instant: Date
    ) async throws -> FinancialEngineRead {
        switch await commands.retainEntry(review) {
        case .notRetained(let error):
            throw error
        case .unknown(let error):
            pendingEntry = review
            retentionUnknown = true
            throw error
        case .retained:
            retentionUnknown = false
        }
        switch await commands.commit(review, at: instant) {
        case .accepted(let accepted):
            return accepted
        case .rejected(_, let error):
            pendingEntry = review
            throw error
        case .changedAuthority, .unknown:
            pendingEntry = review
            throw DomainValidationError.conflict
        }
    }

    func resolve(_ entry: NativeReviewedLedgerCommand, discard: Bool) async throws -> NativeReviewedCommandAbandonment {
        guard pendingEntry == entry else { throw DomainValidationError.conflict }
        let result: NativeReviewedCommandAbandonment
        if discard {
            result = try await commands.settleEntry(entry, at: Date())
        } else {
            let accepted = try await executeEntry(entry, at: Date())
            result = .init(read: accepted, disposition: .saved)
        }
        pendingEntry = try await commands.pendingEntry(in: result.read)
        retentionUnknown = false
        return result
    }
}

extension MacLedger {
    var canSave: Bool { canWrite && !changingBook && !bookReadFailed && !retentionUnknown && pendingEntry == nil }

    func submit(_ entry: NativeEntrySession, amounts: NativeEntryAmounts?) async {
        guard canSave, entry.ledger === session, !entry.busy, !entry.saved else { return }
        await changeRecords {
            await entry.save(amounts: amounts)
            return entry.saved
        }
    }

    func saveEntry(_ save: (MacEntrySession, FinancialEngineRead) async throws -> FinancialEngineRead)
        async throws -> MacEntryInput.Submission
    {
        guard canSave, let session = entrySession, let read else {
            throw DomainValidationError.conflict
        }
        do {
            try await changeRecords {
                try await accept(save(session, read))
                return true
            }
            return .saved
        } catch {
            guard session.pendingEntry != nil else { throw error }
            return .recovery
        }
    }

    func resolveEntry(_ entry: NativeReviewedLedgerCommand, discard: Bool) async -> NativeReviewedCommandDisposition? {
        guard !changingBook, let entrySession, discard || entry.basis.accessRevision == read?.basis.accessRevision
        else { return nil }
        do {
            var disposition: NativeReviewedCommandDisposition?
            try await changeRecords {
                let result = try await entrySession.resolve(entry, discard: discard)
                try await accept(result.read)
                await entries.removeResolved(entry.operationID, saved: result.disposition == .saved)
                disposition = result.disposition
                return disposition == .saved
            }
            return disposition
        } catch {
            entrySession.recoveryFailed = true
            return nil
        }
    }

}

extension MacLedger {
    func apply(
        in read: FinancialEngineRead, prepare: (UUID, Date) throws -> LedgerCommand
    ) async -> Bool {
        guard canSave, let session, self.read?.basis == read.basis else { return false }
        let instant = Date()
        do {
            let command = try prepare(session.deviceID, instant)
            var accepted = false
            await changeRecords {
                accepted = await session.commitOnce(command, expectedBasis: read.basis, at: instant)
                if session.failure == .unknownOutcome {
                    entrySession?.recover(command.identity.operationID, in: session)
                }
                return accepted
            }
            return accepted
        } catch { return false }
    }
}
