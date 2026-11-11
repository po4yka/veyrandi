public import Foundation

extension LedgerBook {
    /// The same operations as `command` under a new operation identity, expecting the revisions of the book now.
    /// It lets a person keep a version that the fixed sync order rejected; the book still checks every operation.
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
