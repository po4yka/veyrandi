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
        try requireLinks(of: events, in: try book.applying(command, at: instant).book)
        return command
    }

    /// A refund never stays without its purchase, and a settlement must still fit its deposit.
    private static func requireLinks(of restored: [LedgerEvent], in book: LedgerBook) throws {
        for event in restored {
            guard let source = event.content.annotations.settles else { continue }
            guard let value = book.events.first(where: { $0.id == source.id && $0.metadata.state.isActive }) else {
                throw DomainValidationError.invalidState("linked record source")
            }
            if value.components.contains(where: { $0.purpose == .depositExposure }) {
                guard try !NativeDeposit.state(of: value, in: book).outstanding.isNegative else {
                    throw DomainValidationError.invalidValue("settlement amount")
                }
            } else if try NativePurchaseRefund.remaining(of: value, in: book)?.isNegative == true {
                throw DomainValidationError.invalidValue("settlement amount")
            }
        }
    }

    /// The simple form can represent the record, so it can be edited and duplicated.
    public static func canEdit(_ event: LedgerEvent) -> Bool {
        (try? NativeEntryReviewSupport.requireSimple(event)) != nil
    }

    public static func trash(
        _ selected: [ScopedReference<LedgerEvent>], book: LedgerBook, deviceID: UUID,
        operationID: UUID, at instant: Date
    ) throws -> LedgerCommand {
        guard !selected.isEmpty else { throw DomainValidationError.invalidValue("empty record selection") }
        guard Set(selected).count == selected.count else { throw DomainValidationError.duplicateIdentity }
        var chosen: [EntityID<LedgerEvent>: LedgerEvent] = [:]
        for reference in selected {
            try reference.require(spaceID: book.spaceID)
            guard let event = book.events.first(where: { $0.id == reference.id }) else {
                throw DomainValidationError.missingReference("selected record")
            }
            chosen[event.id] = event
            // Active refunds and settlements go with their source. One already in Trash stays in its own group.
            for linked in book.linkedRecords(of: event.id) { chosen[linked.id] = linked }
        }
        let events = chosen.values.sorted { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }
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
