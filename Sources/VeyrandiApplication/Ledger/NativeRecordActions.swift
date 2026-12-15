public import Foundation
public import VeyrandiCore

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
        let capital = entry.snapshots.map {
            ExpectedLedgerRevision(
                target: .capitalSnapshot(.init(spaceID: book.spaceID, id: $0.id)), revision: $0.metadata.revision)
        }
        let expected =
            events.map {
                ExpectedLedgerRevision(
                    target: .event(.init(spaceID: book.spaceID, id: $0.id)),
                    revision: $0.metadata.revision)
            } + capital + revived.expected
        let values =
            [
                "restore", book.spaceID.rawValue.uuidString, selected.id.rawValue.uuidString,
                deviceID.uuidString, String(instant.timeIntervalSinceReferenceDate),
            ]
            + events.flatMap {
                [$0.id.rawValue.uuidString, String($0.metadata.revision.rawValue)]
            }
            + (capital + revived.expected).map { String(reflecting: $0) }
        let digest = try CommandFingerprint.digest(values)
        let command = try LedgerCommand(
            identity: .init(operationID: operationID, payloadDigest: digest, expectedRevisions: expected),
            operations: [.restore(selected.id)] + revived.operations, authorDeviceID: deviceID)
        try requireLinks(of: events, in: try book.applying(command, at: instant).book)
        return command
    }

    private static func requireLinks(of restored: [LedgerEvent], in book: LedgerBook) throws {
        for event in restored {
            let covered = Set(event.content.annotations.refundLinks.compactMap { $0.purchase?.id })
            if !covered.isEmpty {
                let active = book.events.filter { $0.metadata.state.isActive }.flatMap(\.components).map(\.id)
                guard covered.isSubset(of: active) else {
                    throw DomainValidationError.invalidState("linked record source")
                }
            }
            guard let source = event.content.annotations.settles else { continue }
            guard let value = book.events.first(where: { $0.id == source.id && $0.metadata.state.isActive }) else {
                throw DomainValidationError.invalidState("linked record source")
            }
            if try NativePurchaseRefund.remaining(of: value, in: book)?.isNegative == true {
                throw DomainValidationError.invalidValue("settlement amount")
            }
        }
    }

    public static func canEdit(_ event: LedgerEvent) -> Bool {
        event.isEditableInEntryForm
    }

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
                        parent: category.parent, applicability: category.applicability, icon: category.icon,
                        color: category.color)))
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
        }
        let components = Set(chosen.values.flatMap(\.components).map(\.id))
        for source in selected {
            for linked in book.linkedRecords(of: source.id) {
                let covered = Set(linked.content.annotations.refundLinks.compactMap { $0.purchase?.id })
                if covered.isSubset(of: components) { chosen[linked.id] = linked }
            }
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
        let digest = try CommandFingerprint.digest(values)
        let command = try LedgerCommand(
            identity: .init(operationID: operationID, payloadDigest: digest, expectedRevisions: expected),
            operations: [.trashEvents(Set(events.map(\.id)))], authorDeviceID: deviceID)
        _ = try book.applying(command, at: instant)
        return command
    }

}

extension NativeRecordActions {
    public static func revertEdits(
        _ changes: [(edited: LedgerEvent, prior: LedgerEvent)], book: LedgerBook, deviceID: UUID,
        operationID: UUID, at instant: Date
    ) throws -> LedgerCommand {
        guard !changes.isEmpty, Set(changes.map { $0.edited.id }).count == changes.count else {
            throw DomainValidationError.conflict
        }
        let events = try changes.map { edited, prior in
            try NativeRecordCommand.requireCurrent(edited, in: book)
            try prior.metadata.require(spaceID: book.spaceID)
            guard edited.id == prior.id, prior.metadata.state.isActive else { throw DomainValidationError.conflict }
            return try LedgerEvent(
                id: prior.id, metadata: edited.metadata, dates: prior.dates, content: prior.content,
                origin: prior.origin)
        }
        let intent = ["revertEdits"] + changes.map { String($0.prior.metadata.revision.rawValue) }
        return try NativeRecordCommand.correcting(
            events, intent: intent, book: book, deviceID: deviceID, operationID: operationID, at: instant)
    }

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
        let digest = try CommandFingerprint.digest(values)
        let command = try LedgerCommand(
            identity: .init(operationID: operationID, payloadDigest: digest, expectedRevisions: [expected]),
            operations: [.event(event)], authorDeviceID: deviceID, detailedHistory: true)
        _ = try book.applying(command, at: instant)
        return command
    }
}

public enum NativeRecordUndo {
    public static func trashGroup(
        of records: Set<EntityID<LedgerEvent>>, in book: LedgerBook
    ) -> ScopedReference<TrashGroup>? {
        book.trash.first { Set($0.priorEvents.map(\.id)) == records }
            .map { .init(spaceID: book.spaceID, id: $0.group.id) }
    }
}
