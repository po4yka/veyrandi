import Foundation
public import VeyrandiCore

/// Readable lists of records for a statement PDF and a CSV of chosen records. Not a restore archive.
public enum NativeRecordListing {
    public struct Line: Hashable, Sendable {
        public let event: LedgerEvent
        /// The movement of the unit in this record.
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

    /// The opening balance, then each active record of the unit from the opening day to `through`, oldest first.
    public static func statement(
        _ unit: ScopedReference<AccountUnit>, book: LedgerBook, through: FinancialDate
    ) throws -> Statement {
        try unit.require(spaceID: book.spaceID)
        guard let record = book.units.first(where: { $0.id == unit.id }),
            let opening = book.openings.first(where: {
                $0.accountUnit.id == unit.id && $0.metadata.state.hasFinancialEffect
            })
        else { throw DomainValidationError.missingReference("statement unit") }
        let events = book.events.filter {
            $0.metadata.state.isActive && $0.dates.financialDate >= opening.date
                && $0.dates.financialDate <= through && $0.movements.contains { $0.accountUnit.id == unit.id }
        }
        .sorted { ($0.dates.financialDate, $0.dates.recordedAt) < ($1.dates.financialDate, $1.dates.recordedAt) }
        var balance = opening.amount
        var lines: [Line] = []
        for event in events {
            let amount = try event.movements.filter { $0.accountUnit.id == unit.id }
                .reduce(Money("0", currency: record.currency)) { try $0.adding($1.amount) }
            balance = try balance.adding(amount)
            lines.append(.init(event: event, amount: amount, balance: balance))
        }
        return .init(unit: record, openingDate: opening.date, opening: opening.amount, lines: lines, closing: balance)
    }

    /// One row for each account of each record: date, account, amount, currency, payee, category, note. The share
    /// sheet writes this text as a CSV file, so it starts with the UTF-8 byte order mark that Excel needs to read
    /// Cyrillic and accented names.
    public static func csv(_ events: [LedgerEvent], book: LedgerBook) throws -> String {
        let header = NativeCSVCell.row(
            ["Date", "Account", "Amount", "Currency", "Payee", "Category", "Note"].map { .scalar($0) })
        let rows = try events.flatMap { event in
            let payee = event.components.compactMap(\.counterparty).first.flatMap { reference in
                book.catalog.counterparties.first { $0.id == reference.id }?.name
            }
            let category = event.content.classifications.compactMap(\.category).first.flatMap { reference in
                book.catalog.categories.first { $0.id == reference.id }?.name
            }
            let date = event.dates.financialDate
            let unitIDs = event.movements.map(\.accountUnit.id).reduce(into: [EntityID<AccountUnit>]()) {
                if !$0.contains($1) { $0.append($1) }
            }
            return try unitIDs.map { id in
                let movements = event.movements.filter { $0.accountUnit.id == id }
                let amount = try movements.dropFirst().reduce(movements[0].amount) { try $0.adding($1.amount) }
                let unit = book.units.first { $0.id == id }
                let account = unit.flatMap { unit in book.accounts.first { $0.id == unit.account.id } }
                return NativeCSVCell.row([
                    .scalar(String(format: "%04d-%02d-%02d", date.year, date.month, date.day)),
                    .text(account?.name ?? ""), .scalar(amount.amount.canonicalString),
                    .scalar(amount.currency.code), .text(payee ?? ""), .text(category ?? ""),
                    .text(event.content.note ?? ""),
                ])
            }
        }
        return "\u{FEFF}" + ([header] + rows).joined(separator: "\n") + "\n"
    }
}
