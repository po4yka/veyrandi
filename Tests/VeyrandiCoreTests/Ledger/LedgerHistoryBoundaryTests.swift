import Foundation
import Testing
import VeyrandiCore

@Suite("History before the opening of an account")
struct LedgerHistoryBoundaryTests {
    private let ledger: LedgerFixture
    private let opening: AccountOpening
    private let instant = Date(timeIntervalSince1970: 100)

    init() throws {
        ledger = try LedgerFixture()
        opening = try AccountOpening(
            metadata: ledger.metadata, unit: ledger.unit, amount: Money("100", currency: .eur),
            date: FinancialDate(year: 2026, month: 11, day: 1))
    }

    private func book(_ events: [LedgerEvent]) throws -> LedgerBook {
        try LedgerBook(spaceID: ledger.metadata.spaceID).applying(
            LedgerCommand(
                identity: CommandIdentity(payloadDigest: "book-\(events.count)"),
                operations: [.account(ledger.account), .unit(ledger.unit), .opening(opening)]
                    + events.map { .event($0) }, authorDeviceID: UUID()),
            at: instant
        ).book
    }

    @Test("An event before the opening of its account changes no balance on any date")
    func historyChangesNoBalance() throws {
        let current = try ledger.expense("10", date: FinancialDate(year: 2026, month: 11, day: 2))
        let origin = try LedgerEventOrigin(
            agent: "Laptop agent",
            imported: LedgerEventImport(
                id: UUID(), sourceKind: .statement, sourceLabel: "Card 2026", quote: nil, inferred: [.category]))
        let history = try [
            (FinancialDate(year: 2026, month: 10, day: 31), "40"), (FinancialDate(year: 2026, month: 10, day: 1), "7"),
            (FinancialDate(year: 2025, month: 12, day: 31), "1000"),
        ].map { day, amount in
            let event = try ledger.expense(amount, date: day)
            return try LedgerEvent(
                id: event.id, metadata: event.metadata, dates: event.dates, content: event.content, origin: origin)
        }
        let without = try book([current])
        let with = try book([current] + history)
        #expect(with.events.count == without.events.count + 3)
        let unit = ScopedReference<AccountUnit>(spaceID: ledger.metadata.spaceID, id: ledger.unit.id)
        var day = try FinancialDate(year: 2025, month: 12, day: 1)
        let last = try FinancialDate(year: 2027, month: 1, day: 31)
        var checked = 0
        while day <= last {
            let balances = (try with.balances(asOf: day), try without.balances(asOf: day))
            #expect(balances.0 == balances.1, "\(day)")
            let single = (try with.balance(for: unit, asOf: day), try without.balance(for: unit, asOf: day))
            #expect(single.0 == single.1, "\(day)")
            day = try day.adding(days: 1)
            checked += 1
        }
        #expect(checked == 427)
        let before = try with.balance(for: unit, asOf: FinancialDate(year: 2026, month: 10, day: 31))
        #expect(before.basis == .unknownBeforeOpening)
        let after = try with.balance(for: unit, asOf: FinancialDate(year: 2026, month: 11, day: 2))
        let ninety = try Money("90", currency: .eur)
        #expect(after.basis == .anchored(ninety))
    }
}
