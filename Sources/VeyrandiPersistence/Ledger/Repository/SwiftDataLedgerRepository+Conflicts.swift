public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

extension SwiftDataLedgerRepository {
    public func versions(of command: NativeSyncCommand, spaceID: SpaceID) async throws -> NativeSyncConflictVersions {
        guard spaceID == self.spaceID else { throw DomainValidationError.scopeMismatch }
        return try LedgerStoreGate.withOrderedStores(writeStores) {
            try comparison(command)
        }
    }

    public func resolve(
        _ review: NativeSyncConflictVersions, keepRejected: Bool, alreadyDismissed: Bool, at instant: Date
    ) async throws {
        guard review.basis.spaceID == spaceID else { throw NativeSyncError.operationConflict }
        try LedgerStoreGate.withOrderedStores(writeStores) {
            let read = try readLocked(spaceID: spaceID)
            guard review.basis.storeID == read.basis.storeID, review.basis.principal == read.basis.principal,
                review.basis.accessRevision == read.basis.accessRevision,
                review.membership == (try access?.read(spaceID: spaceID))
            else { throw NativeSyncError.operationConflict }
            if keepRejected, let proposal = review.proposal, read.ledger.accepted(proposal) { return }
            guard review.basis == read.basis else { throw NativeSyncError.operationConflict }
            let current = try comparison(review.command, read: read)
            guard current == review else { throw NativeSyncError.operationConflict }
            if current.status == .applied {
                guard keepRejected else { throw NativeSyncError.operationConflict }
                return
            }
            guard keepRejected else { return }
            guard !alreadyDismissed, let proposal = current.proposal else { throw NativeSyncError.operationConflict }
            _ = try applyLocked(proposal, expectedBasis: review.basis, at: instant)
        }
    }

    private func comparison(_ command: NativeSyncCommand, read: FinancialEngineRead? = nil) throws
        -> NativeSyncConflictVersions
    {
        let read = try read ?? readLocked(spaceID: spaceID)
        let decoded = try NativeSyncPayloadWire.decode(command.payload, known: read.ledger.units)
        return try .init(
            command: command, decoded: decoded, read: read, membership: access?.read(spaceID: spaceID))
    }
}
