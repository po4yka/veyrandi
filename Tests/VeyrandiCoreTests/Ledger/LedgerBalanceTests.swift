import Foundation
import Testing
import VeyrandiCore

@Suite("Ledger as-of balances")
struct LedgerBalanceTests {
    @Test("Opening excludes earlier history and future or trashed activity")
    func dateAndTrashCutoff() throws {
        let fixture = try LedgerFixture()
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("100", currency: .eur), date: day(1)
        )
        let events = [
            try fixture.expense("20", date: FinancialDate(year: 2026, month: 9, day: 30)),
            try fixture.expense("10", date: day(2)),
            try fixture.expense("25", date: day(5)),
            try fixture.expense("50", date: day(3), state: .trashed(removedAt: Date(timeIntervalSince1970: 100))),
        ]
        #expect(
            try LedgerBalance.asOf(day(3), opening: opening, events: events) == .anchored(Money("90", currency: .eur)))
        #expect(
            try LedgerBalance.asOf(day(5), opening: opening, events: events) == .anchored(Money("65", currency: .eur)))
        #expect(
            try LedgerBalance.asOf(FinancialDate(year: 2026, month: 9, day: 30), opening: opening, events: events)
                == .unknownBeforeOpening
        )
    }

    @Test("Corrected event replaces its effect and a separate purchase stays separate")
    func correctionAndSeparatePurchase() throws {
        let fixture = try LedgerFixture()
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("100", currency: .eur), date: day(1)
        )
        let events = [try fixture.expense("10", date: day(2)), try fixture.expense("5", date: day(3))]
        #expect(
            try LedgerBalance.asOf(day(3), opening: opening, events: events) == .anchored(Money("85", currency: .eur)))
    }

    @Test("Duplicate event identity cannot count twice in a balance")
    func duplicateEventRejected() throws {
        let fixture = try LedgerFixture()
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("0", currency: .eur), date: day(1)
        )
        let event = try fixture.expense("10", date: day(2))
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try LedgerBalance.asOf(day(3), opening: opening, events: [event, event])
        }
    }

    @Test("Archive retains effects while a trashed opening provides no basis")
    func archiveAndOpeningTrash() throws {
        let fixture = try LedgerFixture()
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("100", currency: .eur), date: day(1)
        )
        let archived = try fixture.expense("10", date: day(2), state: .archived)
        #expect(
            try LedgerBalance.asOf(day(3), opening: opening, events: [archived])
                == .anchored(Money("90", currency: .eur))
        )
        let deletedMetadata = try RecordMetadata(
            spaceID: fixture.metadata.spaceID, createdAt: Date(timeIntervalSince1970: 0),
            state: .trashed(removedAt: Date(timeIntervalSince1970: 100))
        )
        let deletedOpening = try AccountOpening(
            metadata: deletedMetadata, unit: fixture.unit, amount: Money("100", currency: .eur), date: day(1)
        )
        #expect(try LedgerBalance.asOf(day(3), opening: deletedOpening, events: []) == .unavailableOpening)
    }

    @Test("Book balances equal the per-unit balances across opening states")
    func bookBalancesMatchPerUnitBalances() throws {
        let fixture = try LedgerFixture()
        let metadata = fixture.metadata
        func makeUnit(_ name: String) throws -> (Account, AccountUnit) {
            let account = try Account(metadata: metadata, name: name, type: .bank)
            let unit = try AccountUnit(
                metadata: metadata, account: .init(spaceID: metadata.spaceID, id: account.id), currency: .eur)
            return (account, unit)
        }
        let (accountA, anchored) = try makeUnit("A")
        let (accountB, negative) = try makeUnit("B")
        let (accountC, late) = try makeUnit("C")
        let (accountD, unopened) = try makeUnit("D")
        func opening(_ unit: AccountUnit, _ amount: String, day openDay: Int) throws -> AccountOpening {
            try AccountOpening(
                metadata: metadata, unit: unit, amount: Money(amount, currency: .eur), date: day(openDay))
        }
        func spend(_ unit: AccountUnit, _ amount: String, day spendDay: Int, state: LifecycleState = .active) throws
            -> LedgerEvent
        {
            let eventMetadata = try RecordMetadata(
                spaceID: metadata.spaceID, createdAt: metadata.createdAt, state: state)
            let component = try EventComponent(
                metadata: eventMetadata, purpose: .expense, amount: Money(amount, currency: .eur))
            let movement = try AccountMovement(
                metadata: eventMetadata, component: .init(spaceID: metadata.spaceID, id: component.id),
                unit: unit, amount: Money(amount, currency: .eur).negated())
            return try LedgerEvent(
                metadata: eventMetadata, dates: DateRoles(financialDate: day(spendDay)),
                content: .init(components: [component], movements: [movement]))
        }
        let book = try LedgerBook(
            spaceID: metadata.spaceID, accounts: [accountA, accountB, accountC, accountD],
            units: [anchored, negative, late, unopened],
            openings: [
                opening(anchored, "100", day: 1), opening(negative, "5", day: 1), opening(late, "50", day: 10),
            ],
            events: [
                spend(anchored, "10", day: 2),
                spend(anchored, "50", day: 3, state: .trashed(removedAt: Date(timeIntervalSince1970: 100))),
                spend(anchored, "7", day: 9),
                spend(negative, "8", day: 4),
                spend(late, "1", day: 12),
            ])
        let balances = try book.balances(asOf: day(5))
        #expect(balances.map(\.unit.id) == [anchored.id, negative.id, late.id, unopened.id])
        #expect(
            balances.map(\.basis) == [
                .anchored(try Money("90", currency: .eur)), .anchored(try Money("-3", currency: .eur)),
                .unknownBeforeOpening, .unavailableOpening,
            ])
        #expect(
            balances.map(\.deficit) == [
                try Money("0", currency: .eur), try Money("3", currency: .eur), nil, nil,
            ])
        for balance in balances {
            #expect(try book.balance(for: balance.unit, asOf: day(5)) == balance)
        }
    }

    private func day(_ day: Int) throws -> FinancialDate {
        try FinancialDate(year: 2026, month: 10, day: day)
    }
}

extension LedgerFixture {
    func expense(_ value: String, date: FinancialDate, state: LifecycleState = .active) throws -> LedgerEvent {
        let eventMetadata = try RecordMetadata(spaceID: metadata.spaceID, createdAt: metadata.createdAt, state: state)
        let component = try EventComponent(
            metadata: eventMetadata, purpose: .expense, amount: Money(value, currency: .eur))
        let movement = try AccountMovement(
            metadata: eventMetadata, component: .init(spaceID: metadata.spaceID, id: component.id),
            unit: unit, amount: Money(value, currency: .eur).negated()
        )
        return try LedgerEvent(
            metadata: eventMetadata, dates: DateRoles(financialDate: date),
            content: .init(components: [component], movements: [movement])
        )
    }
}
