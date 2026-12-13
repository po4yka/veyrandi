public import Foundation
public import VeyrandiCore

public struct NativeRecordCSV: Sendable {
    public let data: Data
    public let rows: Int
    public let records: Int

    public static func encode(from start: FinancialDate, through end: FinancialDate, book: LedgerBook) throws -> Self {
        guard start <= end else { throw DomainValidationError.outOfRange("CSV period") }
        let events = book.events.filter {
            $0.metadata.state.isActive && $0.dates.financialDate >= start && $0.dates.financialDate <= end
        }.sorted { ($0.dates.financialDate, $0.dates.recordedAt) < ($1.dates.financialDate, $1.dates.recordedAt) }
        return try RecordCSVIndex(book).encode(events)
    }

    public static func encode(_ ids: [EntityID<LedgerEvent>], book: LedgerBook) throws -> Self {
        guard Set(ids).count == ids.count else { throw DomainValidationError.conflict }
        let records = try ids.map { id in
            guard let event = book.event(id: id), event.metadata.state.isActive else {
                throw DomainValidationError.conflict
            }
            return event
        }
        return try RecordCSVIndex(book).encode(records)
    }
}

private struct RecordCSVIndex {
    let accounts: [EntityID<AccountUnit>: String]
    let categories: [EntityID<VeyrandiCore.Category>: String]
    let payees: [EntityID<Counterparty>: String]

    init(_ book: LedgerBook) {
        let names = Dictionary(uniqueKeysWithValues: book.accounts.map { ($0.id, $0.name) })
        accounts = Dictionary(uniqueKeysWithValues: book.units.map { ($0.id, names[$0.account.id] ?? "") })
        categories = Dictionary(uniqueKeysWithValues: book.catalog.categories.map { ($0.id, $0.name) })
        payees = Dictionary(uniqueKeysWithValues: book.catalog.counterparties.map { ($0.id, $0.name) })
    }

    func encode(_ events: [LedgerEvent]) throws -> NativeRecordCSV {
        let titles = [
            "Date", "Kind", "Amount", "Currency", "Account", "Category", "Note", "Payee",
            "EventID", "ComponentID", "MovementID", "AllocationID", "AllocationAmount", "AllocationCurrency",
            "AllocationNote", "ComponentAmount", "ComponentCurrency",
        ]
        var bytes = NativeCSVCell.byteOrderMark
        var count = 0
        func append(_ cells: [NativeCSVCell]) throws {
            try Task.checkCancellation()
            let line = NativeCSVCell.row(cells) + "\n"
            guard line.utf8.count <= 64 * 1024 * 1024 - bytes.count else { throw NativeBackupProtectionError.tooLarge }
            bytes.append(contentsOf: line.utf8)
            count += 1
        }
        try append(titles.map { .scalar($0) })
        for event in events {
            let components = Dictionary(uniqueKeysWithValues: event.components.map { ($0.id, $0) })
            var groups = Dictionary(grouping: event.content.classifications, by: { $0.component.id })
            var emitted = Set<EntityID<EventComponent>>()
            for movement in event.movements {
                guard let component = components[movement.component.id] else {
                    throw DomainValidationError.missingReference("CSV component")
                }
                let parts = groups.removeValue(forKey: component.id) ?? []
                let amount = emitted.insert(component.id).inserted ? component.amount : nil
                try append(cells(event, component, movement, parts.count == 1 ? parts.first : nil, amount))
                if parts.count > 1 {
                    for part in parts { try append(cells(event, component, nil, part, nil)) }
                }
            }
            for component in event.components {
                for part in groups[component.id] ?? [] { try append(cells(event, component, nil, part, nil)) }
            }
        }
        return .init(data: bytes, rows: count - 1, records: events.count)
    }

    private func cells(
        _ event: LedgerEvent, _ component: EventComponent, _ movement: AccountMovement?, _ part: ClassificationSplit?,
        _ amount: Money?
    ) -> [NativeCSVCell] {
        [
            .scalar(NativePersonalAPIRecords.dateText(event.dates.financialDate)),
            .scalar(movement == nil ? "classification" : component.purpose.rawValue),
            .scalar(movement?.amount.amount.canonicalString ?? ""), .scalar(movement?.amount.currency.code ?? ""),
            .text(movement.flatMap { accounts[$0.accountUnit.id] } ?? ""),
            .text(part?.category.flatMap { categories[$0.id] } ?? ""),
            .text(movement == nil ? "" : event.content.note ?? ""),
            .text(component.counterparty.flatMap { payees[$0.id] } ?? ""),
            .scalar(event.id.rawValue.uuidString), .scalar(component.id.rawValue.uuidString),
            .scalar(movement?.id.rawValue.uuidString ?? ""), .scalar(part?.id.rawValue.uuidString ?? ""),
            .scalar(part?.amount.amount.canonicalString ?? ""), .scalar(part?.amount.currency.code ?? ""),
            .text(part?.note ?? ""),
            .scalar(amount?.amount.canonicalString ?? ""), .scalar(amount?.currency.code ?? ""),
        ]
    }
}
