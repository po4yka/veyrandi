public import Foundation

extension LedgerBook {
    public func previewing(_ proposed: LedgerCommand, committedAt: Date) throws -> LedgerBook {
        let instant = proposed.identity.expectedRevisions.reduce(committedAt) { latest, expected in
            max(latest, metadata(for: expected.target)?.updatedAt ?? latest)
        }
        return try applying(proposed, at: instant).book
    }

    public func matchesRebasedEvent(_ proposed: LedgerEvent) throws -> Bool {
        guard let current = event(id: proposed.id), current.metadata.state == proposed.metadata.state else {
            return false
        }
        let unchanged = try LedgerRevisionRules(spaceID: spaceID, units: units, agentCommand: false).rebasedEvent(
            current, previous: current, at: proposed.metadata.updatedAt)
        return unchanged == proposed
    }

    public func rebased(_ command: LedgerCommand, operationID: UUID) throws -> LedgerCommand {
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
