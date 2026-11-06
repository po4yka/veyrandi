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
        let revived = try revival(of: events, book: book, at: instant)
        let expected =
            events.map {
                ExpectedLedgerRevision(
                    target: .event(.init(spaceID: book.spaceID, id: $0.id)),
                    revision: $0.metadata.revision)
            } + revived.expected
        let values =
            [
                "restore", book.spaceID.rawValue.uuidString, selected.id.rawValue.uuidString,
                deviceID.uuidString, String(instant.timeIntervalSinceReferenceDate),
            ]
            + events.flatMap {
                [$0.id.rawValue.uuidString, String($0.metadata.revision.rawValue)]
            }
            + revived.expected.map { String(reflecting: $0) }
        let digest = SHA256.hash(data: try JSONEncoder().encode(values))
            .map { String(format: "%02x", $0) }.joined()
        let command = try LedgerCommand(
            identity: .init(operationID: operationID, payloadDigest: digest, expectedRevisions: expected),
            operations: [.restore(selected.id)] + revived.operations, authorDeviceID: deviceID)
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
                try NativeDeposit.requireCashCovered(of: value, in: book)
            } else if try NativePurchaseRefund.remaining(of: value, in: book)?.isNegative == true {
                throw DomainValidationError.invalidValue("settlement amount")
            }
        }
    }

    /// The simple form can represent the record, so it can be edited and duplicated.
    public static func canEdit(_ event: LedgerEvent) -> Bool {
        (try? NativeEntryReviewSupport.requireSimple(event)) != nil
    }

    /// The categories of the records. A parent category comes back with its child.
    private static func categoriesWithParents(
        of events: [LedgerEvent], book: LedgerBook
    ) -> Set<EntityID<VeyrandiCore.Category>> {
        var found = Set(events.flatMap(\.content.classifications).compactMap(\.category?.id))
        var pending = found
        while !pending.isEmpty {
            let parents = book.catalog.categories.filter { pending.contains($0.id) }.compactMap(\.parent?.id)
            pending = Set(parents).subtracting(found)
            found.formUnion(pending)
        }
        return found
    }

    /// A restored record must stay visible, so restore also brings back the archived accounts and categories that
    /// it names, as Undo import leaves them.
    private static func revival(
        of events: [LedgerEvent], book: LedgerBook, at instant: Date
    ) throws -> (operations: [LedgerCommandOperation], expected: [ExpectedLedgerRevision]) {
        func isArchived(_ metadata: RecordMetadata) -> Bool {
            if case .archived = metadata.state { true } else { false }
        }
        func active(_ metadata: RecordMetadata) throws -> RecordMetadata {
            try RecordMetadata(
                spaceID: metadata.spaceID, revision: metadata.revision, createdAt: metadata.createdAt,
                updatedAt: max(instant, metadata.updatedAt), state: .active)
        }
        let unitIDs = Set(events.flatMap(\.movements).map(\.accountUnit.id))
        let units = book.units.filter { unitIDs.contains($0.id) }
        let accountIDs = Set(units.map(\.account.id))
        let categoryIDs = categoriesWithParents(of: events, book: book)
        var operations: [LedgerCommandOperation] = []
        var expected: [ExpectedLedgerRevision] = []
        for unit in units where isArchived(unit.metadata) {
            operations.append(
                .unit(
                    try AccountUnit(
                        id: unit.id, metadata: active(unit.metadata), account: unit.account, currency: unit.currency)))
            expected.append(
                .init(target: .unit(.init(spaceID: book.spaceID, id: unit.id)), revision: unit.metadata.revision))
        }
        for account in book.accounts where accountIDs.contains(account.id) && isArchived(account.metadata) {
            operations.append(
                .account(
                    try Account(
                        id: account.id, metadata: active(account.metadata), name: account.name, type: account.type,
                        inclusion: account.inclusion, expiry: account.expiry)))
            expected.append(
                .init(
                    target: .account(.init(spaceID: book.spaceID, id: account.id)),
                    revision: account.metadata.revision))
        }
        for category in book.catalog.categories
        where categoryIDs.contains(category.id) && isArchived(category.metadata) {
            operations.append(
                .category(
                    try VeyrandiCore.Category(
                        id: category.id, metadata: active(category.metadata), name: category.name,
                        parent: category.parent, applicability: category.applicability)))
            expected.append(
                .init(
                    target: .category(.init(spaceID: book.spaceID, id: category.id)),
                    revision: category.metadata.revision))
        }
        return (operations, expected)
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

    /// Undo of an in-place edit: the prior content returns only while the record is still the edited version.
    public static func revert(
        _ change: (edited: LedgerEvent, prior: LedgerEvent), book: LedgerBook, deviceID: UUID,
        operationID: UUID, at instant: Date
    ) throws -> LedgerCommand {
        let (edited, prior) = change
        guard edited.id == prior.id, book.events.contains(edited), edited.metadata.state.isActive else {
            throw DomainValidationError.conflict
        }
        let event = try LedgerEvent(
            id: prior.id, metadata: edited.metadata, dates: prior.dates, content: prior.content)
        let expected = ExpectedLedgerRevision(
            target: .event(.init(spaceID: book.spaceID, id: edited.id)), revision: edited.metadata.revision)
        let values = [
            "revert", book.spaceID.rawValue.uuidString, edited.id.rawValue.uuidString,
            String(edited.metadata.revision.rawValue), deviceID.uuidString,
            String(instant.timeIntervalSinceReferenceDate),
        ]
        let digest = SHA256.hash(data: try JSONEncoder().encode(values))
            .map { String(format: "%02x", $0) }.joined()
        let command = try LedgerCommand(
            identity: .init(operationID: operationID, payloadDigest: digest, expectedRevisions: [expected]),
            operations: [.event(event)], authorDeviceID: deviceID, detailedHistory: true)
        _ = try book.applying(command, at: instant)
        return command
    }
}

public enum NativeRecordUndo {
    /// The Trash group that holds exactly these records, so an Undo restores what this action moved and no more.
    public static func trashGroup(
        of records: Set<EntityID<LedgerEvent>>, in book: LedgerBook
    ) -> ScopedReference<TrashGroup>? {
        book.trash.first { Set($0.priorEvents.map(\.id)) == records }
            .map { .init(spaceID: book.spaceID, id: $0.group.id) }
    }
}
