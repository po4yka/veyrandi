public import Foundation
public import VeyrandiApplication
import VeyrandiCore

public struct NativeRecordCSVEncoder: NativeRecordCSVEncoding {
    public init() {}
    public func encode(_ archive: NativeDataArchive) throws -> Data {
        var bytes = NativeCSVCell.byteOrderMark
        try append(Self.headers.map { .scalar($0) }, to: &bytes)
        for snapshot in archive.books {
            try Task.checkCancellation()
            let index = NativeCSVBookIndex(snapshot.source.ledger)
            for opening in snapshot.source.ledger.openings.sorted(by: {
                $0.id.rawValue.uuidString < $1.id.rawValue.uuidString
            }) {
                try append(openingFields(opening, snapshot: snapshot, index: index), to: &bytes)
            }
            for event in snapshot.source.ledger.events.sorted(by: {
                $0.id.rawValue.uuidString < $1.id.rawValue.uuidString
            }) {
                try append(event, snapshot: snapshot, index: index, to: &bytes)
            }
        }
        return bytes
    }
    private func append(
        _ event: LedgerEvent, snapshot: NativeDataBookSnapshot, index: NativeCSVBookIndex, to bytes: inout Data
    ) throws {
        let components = Dictionary(uniqueKeysWithValues: event.components.map { ($0.id, $0) })
        var emitted = Set<EntityID<EventComponent>>()
        for movement in event.movements.sorted(by: { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }) {
            try Task.checkCancellation()
            guard let component = components[movement.component.id] else {
                throw DomainValidationError.missingReference("CSV component")
            }
            let amount = emitted.insert(component.id).inserted ? component.amount : nil
            let account = try index.account(movement.accountUnit)
            let counterparty = try index.counterparty(component.counterparty)
            let fields =
                prefix(
                    snapshot, id: event.id.rawValue, kind: "movement", date: event.dates.financialDate,
                    state: event.metadata.state)
                + [
                    .scalar(component.id.rawValue.uuidString), .scalar(component.purpose.rawValue),
                    .scalar(amount?.amount.canonicalString ?? ""), .scalar(amount?.currency.code ?? ""),
                    .scalar(movement.id.rawValue.uuidString), .scalar(movement.accountUnit.id.rawValue.uuidString),
                    .scalar(account.id.rawValue.uuidString), .text(account.name),
                    .scalar(movement.amount.amount.canonicalString),
                    .scalar(movement.amount.currency.code), .scalar(counterparty?.id.rawValue.uuidString ?? ""),
                    .text(counterparty?.name ?? ""), .text(event.content.note ?? ""),
                ]
            try append(fields + Self.noAllocation, to: &bytes)
        }
        for part in event.content.classifications {
            try Task.checkCancellation()
            guard let component = components[part.component.id] else {
                throw DomainValidationError.missingReference("CSV component")
            }
            try append(
                allocationFields(part, component: component, event: event, snapshot: snapshot, index: index),
                to: &bytes)
        }
    }
    private func allocationFields(
        _ part: ClassificationSplit, component: EventComponent, event: LedgerEvent,
        snapshot: NativeDataBookSnapshot, index: NativeCSVBookIndex
    ) throws -> [NativeCSVCell] {
        let row = prefix(
            snapshot, id: event.id.rawValue, kind: "classification", date: event.dates.financialDate,
            state: event.metadata.state)
        let category = try index.category(part.category)
        let fields: [NativeCSVCell] = [
            .scalar(component.id.rawValue.uuidString), .scalar(component.purpose.rawValue),
        ]
        let allocation: [NativeCSVCell] = [
            .scalar(part.id.rawValue.uuidString), .scalar(category?.id.rawValue.uuidString ?? ""),
            .text(category?.name ?? ""), .scalar(part.amount.amount.canonicalString),
            .scalar(part.amount.currency.code), .text(part.note ?? ""),
        ]
        return row + fields + Self.noMovement + allocation
    }
    private func openingFields(
        _ opening: AccountOpening, snapshot: NativeDataBookSnapshot, index: NativeCSVBookIndex
    ) throws -> [NativeCSVCell] {
        let account = try index.account(opening.accountUnit)
        return
            prefix(
                snapshot, id: opening.id.rawValue, kind: "opening", date: opening.date,
                state: opening.metadata.state)
            + [
                .scalar(""), .scalar(""), .scalar(""), .scalar(""), .scalar(""),
                .scalar(opening.accountUnit.id.rawValue.uuidString),
                .scalar(account.id.rawValue.uuidString), .text(account.name),
                .scalar(opening.amount.amount.canonicalString),
                .scalar(opening.amount.currency.code), .scalar(""), .text(""), .text(""),
            ] + Self.noAllocation
    }
    private func append(_ fields: [NativeCSVCell], to bytes: inout Data) throws {
        let size = fields.reduce(2) { $0 + $1.encodedSize + 1 }
        guard size <= 64 * 1024 * 1024 - bytes.count else { throw NativeBackupProtectionError.tooLarge }
        bytes.append(contentsOf: (NativeCSVCell.row(fields) + "\r\n").utf8)
    }
    private static let allocationHeaders = [
        "allocation_id", "category_id", "category_name", "allocation_amount", "allocation_currency", "allocation_note",
    ]
    private static let noAllocation = Array(repeating: NativeCSVCell.scalar(""), count: allocationHeaders.count)
    private static let movementHeaders = [
        "component_amount", "component_currency", "movement_id", "unit_id", "account_id", "account_name",
        "movement_amount", "movement_currency", "counterparty_id", "counterparty_name", "note",
    ]
    private static let noMovement = Array(repeating: NativeCSVCell.scalar(""), count: movementHeaders.count)
    private static let headers =
        [
            "space_id", "store_id", "record_id", "record_kind", "financial_date", "state",
            "component_id", "purpose",
        ] + movementHeaders + allocationHeaders
    private func prefix(
        _ snapshot: NativeDataBookSnapshot, id: UUID, kind: String, date: FinancialDate,
        state: LifecycleState
    ) -> [NativeCSVCell] {
        let lifecycle: String
        switch state {
        case .active: lifecycle = "active"
        case .archived: lifecycle = "archived"
        case .trashed: lifecycle = "trashed"
        }
        return [
            .scalar(snapshot.source.basis.spaceID.rawValue.uuidString),
            .scalar(snapshot.source.basis.storeID.uuidString),
            .scalar(id.uuidString), .scalar(kind),
            .scalar(String(format: "%04d-%02d-%02d", date.year, date.month, date.day)), .scalar(lifecycle),
        ]
    }
}

struct NativeCSVBookIndex {
    let units: [EntityID<AccountUnit>: AccountUnit]
    let accounts: [EntityID<Account>: Account]
    let counterparties: [EntityID<Counterparty>: Counterparty]
    let categories: [EntityID<VeyrandiCore.Category>: VeyrandiCore.Category]
    init(_ ledger: LedgerBook) {
        units = Dictionary(uniqueKeysWithValues: ledger.units.map { ($0.id, $0) })
        accounts = Dictionary(uniqueKeysWithValues: ledger.accounts.map { ($0.id, $0) })
        counterparties = Dictionary(uniqueKeysWithValues: ledger.catalog.counterparties.map { ($0.id, $0) })
        categories = Dictionary(uniqueKeysWithValues: ledger.catalog.categories.map { ($0.id, $0) })
    }
    func account(_ reference: ScopedReference<AccountUnit>) throws -> Account {
        guard let unit = units[reference.id], let account = accounts[unit.account.id] else {
            throw DomainValidationError.missingReference("CSV account")
        }
        return account
    }
    func counterparty(_ reference: ScopedReference<Counterparty>?) throws -> Counterparty? {
        guard let reference else { return nil }
        guard let value = counterparties[reference.id] else {
            throw DomainValidationError.missingReference("CSV counterparty")
        }
        return value
    }
    func category(_ reference: ScopedReference<VeyrandiCore.Category>?) throws -> VeyrandiCore.Category? {
        guard let reference else { return nil }
        guard let value = categories[reference.id] else { throw DomainValidationError.missingReference("CSV category") }
        return value
    }
}
