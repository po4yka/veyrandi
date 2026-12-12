import Foundation
public import VeyrandiCore

public enum NativeRecordListing {
    public struct Line: Hashable, Sendable {
        public let event: LedgerEvent
        public let movements: [AccountMovement]
        public let classifications: [ClassificationSplit]
        public let amount: Money
        public let balance: Money
    }

    public struct Statement: Hashable, Sendable {
        public let unit: AccountUnit
        public let openingDate: FinancialDate
        public let opening: Money
        public let lines: [Line]
        public let closing: Money
    }

    public static func originalAmounts(in event: LedgerEvent, for movements: [AccountMovement]) -> [EventComponent] {
        let byComponent = Dictionary(grouping: movements, by: { $0.component.id })
        return event.components.filter { part in
            guard let related = byComponent[part.id] else { return false }
            return part.purpose == .retainedDeposit || related.contains { $0.amount.currency != part.amount.currency }
        }
    }

    public static func statement(
        _ unit: ScopedReference<AccountUnit>, book: LedgerBook, through: FinancialDate
    ) throws -> Statement {
        try unit.require(spaceID: book.spaceID)
        guard let record = book.units.first(where: { $0.id == unit.id }),
            let opening = book.openings.first(where: {
                $0.accountUnit.id == unit.id && $0.metadata.state.hasFinancialEffect
            })
        else { throw DomainValidationError.missingReference("statement unit") }
        guard through >= opening.date else { throw DomainValidationError.outOfRange("statement date") }
        let events = book.events.filter {
            $0.metadata.state.hasFinancialEffect && $0.dates.financialDate >= opening.date
                && $0.dates.financialDate <= through && $0.movements.contains { $0.accountUnit.id == unit.id }
        }
        .sorted { ($0.dates.financialDate, $0.dates.recordedAt) < ($1.dates.financialDate, $1.dates.recordedAt) }
        var balance = opening.amount
        var lines: [Line] = []
        for event in events {
            let movements = event.movements.filter { $0.accountUnit.id == unit.id }
            let components = Set(movements.map(\.component.id))
            let classifications = event.content.classifications.filter { components.contains($0.component.id) }
            let amount = try movements.reduce(Money("0", currency: record.currency)) { try $0.adding($1.amount) }
            balance = try balance.adding(amount)
            lines.append(
                .init(
                    event: event, movements: movements, classifications: classifications,
                    amount: amount, balance: balance))
        }
        return .init(unit: record, openingDate: opening.date, opening: opening.amount, lines: lines, closing: balance)
    }
}
