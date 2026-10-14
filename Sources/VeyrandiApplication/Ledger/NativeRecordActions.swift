import CryptoKit
public import Foundation
public import VeyrandiCore

/// A reviewed record command retains one operation identity and all selected source revisions.
public enum NativeRecordActions {
    public static func restore(
        _ selected: ScopedReference<TrashGroup>, book: LedgerBook, deviceID: UUID,
        operationID: UUID, at instant: Date
    ) throws -> LedgerCommand {
        try selected.require(spaceID: book.spaceID)
        guard let entry = book.trash.first(where: { $0.group.id == selected.id }) else {
            throw DomainValidationError.missingReference("selected trash group")
        }
        let events = try entry.priorEvents.map { prior in
            guard let current = book.events.first(where: { $0.id == prior.id }) else {
                throw DomainValidationError.missingReference("removed record")
            }
            return current
        }.sorted { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }
        let expected = events.map {
            ExpectedLedgerRevision(
                target: .event(.init(spaceID: book.spaceID, id: $0.id)),
                revision: $0.metadata.revision)
        }
        let values =
            [
                "restore", book.spaceID.rawValue.uuidString, selected.id.rawValue.uuidString,
                deviceID.uuidString, String(instant.timeIntervalSinceReferenceDate),
            ]
            + events.flatMap {
                [$0.id.rawValue.uuidString, String($0.metadata.revision.rawValue)]
            }
        let digest = SHA256.hash(data: try JSONEncoder().encode(values))
            .map { String(format: "%02x", $0) }.joined()
        let command = try LedgerCommand(
            identity: .init(operationID: operationID, payloadDigest: digest, expectedRevisions: expected),
            operations: [.restore(selected.id)], authorDeviceID: deviceID)
        _ = try book.applying(command, at: instant)
        return command
    }

    public static func trash(
        _ selected: [ScopedReference<LedgerEvent>], book: LedgerBook, deviceID: UUID,
        operationID: UUID, at instant: Date
    ) throws -> LedgerCommand {
        guard !selected.isEmpty else { throw DomainValidationError.invalidValue("empty record selection") }
        guard Set(selected).count == selected.count else { throw DomainValidationError.duplicateIdentity }
        let events = try selected.map { reference in
            try reference.require(spaceID: book.spaceID)
            guard let event = book.events.first(where: { $0.id == reference.id }) else {
                throw DomainValidationError.missingReference("selected record")
            }
            return event
        }.sorted { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }
        let expected = events.map {
            ExpectedLedgerRevision(
                target: .event(.init(spaceID: book.spaceID, id: $0.id)),
                revision: $0.metadata.revision)
        }
        let values =
            [
                "trash", book.spaceID.rawValue.uuidString, deviceID.uuidString,
                String(instant.timeIntervalSinceReferenceDate),
            ]
            + events.flatMap {
                [$0.id.rawValue.uuidString, String($0.metadata.revision.rawValue)]
            }
        let digest = SHA256.hash(data: try JSONEncoder().encode(values))
            .map { String(format: "%02x", $0) }.joined()
        let command = try LedgerCommand(
            identity: .init(operationID: operationID, payloadDigest: digest, expectedRevisions: expected),
            operations: [.trashEvents(Set(events.map(\.id)))], authorDeviceID: deviceID)
        _ = try book.applying(command, at: instant)
        return command
    }
}
