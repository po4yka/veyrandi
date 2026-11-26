public import Foundation

extension LedgerBook {
    public func previewingRebased(_ command: LedgerCommand, committedAt: Date) throws -> LedgerBook {
        let proposed = try rebased(command)
        let instant = proposed.identity.expectedRevisions.reduce(committedAt) { latest, expected in
            max(latest, metadata(for: expected.target)?.updatedAt ?? latest)
        }
        return try applying(proposed, at: instant).book
    }

    public func rebased(_ command: LedgerCommand, operationID: UUID = UUID()) throws -> LedgerCommand {
        let existing = try commandTargets(command).filter { metadata(for: $0) != nil }
        let expected = try existing.map { target in
            guard let revision = metadata(for: target)?.revision else { throw DomainValidationError.conflict }
            return ExpectedLedgerRevision(target: target, revision: revision)
        }
        return try LedgerCommand(
            identity: CommandIdentity(
                operationID: operationID, payloadDigest: command.identity.payloadDigest, expectedRevisions: expected),
            operations: command.operations, authorDeviceID: command.authorDeviceID,
            detailedHistory: command.detailedHistory, reason: command.reason)
    }
}
