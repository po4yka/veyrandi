public import Foundation
public import VeyrandiCore

extension NativeImportCommand {
    static let undoReason = "Undo bank import"

    public static func undo(
        _ imported: LedgerCommand, book: LedgerBook, deviceID: UUID, operationID: UUID, at instant: Date
    ) throws -> LedgerCommand {
        let batch = NativeImportBatch(imported)
        let events = book.events.filter { batch.events.contains($0.id) && $0.metadata.state.hasFinancialEffect }
        guard !events.isEmpty, events.count == batch.events.count else {
            throw DomainValidationError.invalidState("imported records")
        }
        var (operations, expected) = trashing(events, book: book)
        let archive = try batch.archiving(book: book, at: instant)
        operations += archive.operations
        expected += archive.expected
        let values =
            [
                "undo-import", book.spaceID.rawValue.uuidString, deviceID.uuidString, operationID.uuidString,
                String(instant.timeIntervalSinceReferenceDate),
            ] + expected.map { String(reflecting: $0) }
        let digest = try CommandFingerprint.digest(values)
        let command = try LedgerCommand(
            identity: .init(operationID: operationID, payloadDigest: digest, expectedRevisions: expected),
            operations: operations, authorDeviceID: deviceID, reason: undoReason)
        _ = try book.applying(command, at: instant)
        return command
    }

    package static func capitalID(space: SpaceID, importID: UUID, key: String) -> UUID {
        NativeImportIdentity.uuid([space.rawValue.uuidString, importID.uuidString, "capital", key])
    }

    public static func remove(
        importID id: UUID, book: LedgerBook, deviceID: UUID, operationID: UUID,
        at instant: Date
    ) throws -> LedgerCommand? {
        let events = book.events.filter { $0.origin?.imported?.id == id && $0.metadata.state.hasFinancialEffect }
        let snapshots = book.capital.snapshots.filter {
            $0.origin == .imported
                && $0.id.rawValue
                    == capitalID(
                        space: book.spaceID, importID: id, key: NativePersonalAPIRecords.dateText($0.date))
        }
        guard !events.isEmpty || !snapshots.isEmpty else { return nil }
        let (operations, expected) = trashing(events, snapshots: snapshots, book: book)
        let values =
            [
                "remove-import", book.spaceID.rawValue.uuidString, id.uuidString, operationID.uuidString,
                String(instant.timeIntervalSinceReferenceDate),
            ] + expected.map { String(reflecting: $0) }
        let digest = try CommandFingerprint.digest(values)
        let command = try LedgerCommand(
            identity: .init(operationID: operationID, payloadDigest: digest, expectedRevisions: expected),
            operations: operations, authorDeviceID: deviceID, reason: undoReason)
        _ = try book.applying(command, at: instant)
        return command
    }

    private static func trashing(_ events: [LedgerEvent], snapshots: [CapitalSnapshot] = [], book: LedgerBook) -> (
        operations: [LedgerCommandOperation], expected: [ExpectedLedgerRevision]
    ) {
        var seen = Set<EntityID<LedgerEvent>>()
        let removed = (events + events.flatMap { book.linkedRecords(of: $0.id) }).filter { seen.insert($0.id).inserted }
        let expected: [ExpectedLedgerRevision] = removed.map {
            .init(target: .event(.init(spaceID: book.spaceID, id: $0.id)), revision: $0.metadata.revision)
        }
        let capital: [ExpectedLedgerRevision] = snapshots.map {
            .init(target: .capitalSnapshot(.init(spaceID: book.spaceID, id: $0.id)), revision: $0.metadata.revision)
        }
        return ([.trashEvents(Set(removed.map(\.id)), snapshots: Set(snapshots.map(\.id)))], expected + capital)
    }
}

private struct NativeImportBatch {
    var events = Set<EntityID<LedgerEvent>>()
    var accounts = Set<EntityID<Account>>()
    var units = Set<EntityID<AccountUnit>>()
    var categories = Set<EntityID<VeyrandiCore.Category>>()
    var plans = Set<EntityID<RepeatingPayment>>()

    init(_ command: LedgerCommand) {
        for operation in command.operations {
            switch operation {
            case .event(let event): events.insert(event.id)
            case .account(let account): accounts.insert(account.id)
            case .unit(let unit): units.insert(unit.id)
            case .category(let category): categories.insert(category.id)
            case .repeatingPayment(let plan): plans.insert(plan.payment.id)
            default: break
            }
        }
    }

    func archiving(
        book: LedgerBook, at instant: Date
    ) throws -> (operations: [LedgerCommandOperation], expected: [ExpectedLedgerRevision]) {
        let others = book.events.filter { !events.contains($0.id) && $0.metadata.state.hasFinancialEffect }
        let usedUnits = Set(others.flatMap(\.movements).map(\.accountUnit.id))
        let keptChildren = book.catalog.categories.filter {
            $0.metadata.state.isActive && !categories.contains($0.id)
        }
        let usedCategories = Set(others.flatMap(\.content.classifications).compactMap(\.category?.id))
            .union(keptChildren.compactMap(\.parent?.id))
        var operations: [LedgerCommandOperation] = []
        var expected: [ExpectedLedgerRevision] = []
        for unit in book.units where units.contains(unit.id) && !usedUnits.contains(unit.id) {
            operations.append(
                .unit(
                    try AccountUnit(
                        id: unit.id, metadata: Self.archived(unit.metadata, at: instant), account: unit.account,
                        currency: unit.currency)))
            expected.append(
                .init(target: .unit(.init(spaceID: book.spaceID, id: unit.id)), revision: unit.metadata.revision))
        }
        for account in book.accounts where accounts.contains(account.id) {
            guard !book.units.contains(where: { $0.account.id == account.id && usedUnits.contains($0.id) })
            else { continue }
            operations.append(
                .account(
                    try Account(
                        id: account.id, metadata: Self.archived(account.metadata, at: instant), name: account.name,
                        type: account.type, inclusion: account.inclusion, expiry: account.expiry)))
            expected.append(
                .init(
                    target: .account(.init(spaceID: book.spaceID, id: account.id)),
                    revision: account.metadata.revision))
        }
        for category in book.catalog.categories
        where categories.contains(category.id) && !usedCategories.contains(category.id) {
            operations.append(
                .category(
                    try VeyrandiCore.Category(
                        id: category.id, metadata: Self.archived(category.metadata, at: instant), name: category.name,
                        parent: category.parent, applicability: category.applicability, icon: category.icon,
                        color: category.color)))
            expected.append(
                .init(
                    target: .category(.init(spaceID: book.spaceID, id: category.id)),
                    revision: category.metadata.revision))
        }
        let payments = try planArchiving(book: book, at: instant)
        return (operations + payments.operations, expected + payments.expected)
    }

    private func planArchiving(
        book: LedgerBook, at instant: Date
    ) throws -> (operations: [LedgerCommandOperation], expected: [ExpectedLedgerRevision]) {
        var operations: [LedgerCommandOperation] = []
        var expected: [ExpectedLedgerRevision] = []
        for plan in book.planning.repeatingPayments where plans.contains(plan.payment.id) {
            guard plan.payment.metadata.state.isActive,
                !plan.occurrences.contains(where: { $0.metadata.state.hasFinancialEffect }),
                !plan.coverage.contains(where: { $0.metadata.state.hasFinancialEffect })
            else { continue }
            let payment = try RepeatingPayment(
                id: plan.payment.id, metadata: Self.archived(plan.payment.metadata, at: instant),
                direction: plan.payment.direction, rule: plan.payment.rule, lastDay: plan.payment.lastDay)
            operations.append(.repeatingPayment(try NativeOccurrenceCommands.replacing(plan, payment: payment)))
            expected.append(
                .init(
                    target: .repeatingPayment(.init(spaceID: book.spaceID, id: plan.payment.id)),
                    revision: plan.payment.metadata.revision))
        }
        return (operations, expected)
    }

    private static func archived(_ metadata: RecordMetadata, at instant: Date) throws -> RecordMetadata {
        try RecordMetadata(
            spaceID: metadata.spaceID, revision: metadata.revision, createdAt: metadata.createdAt,
            updatedAt: max(instant, metadata.updatedAt), state: .archived)
    }
}
