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

    // The correction rule (a replacement event replaces the effect of the original) is tested in `replacementAndReplay`.
    @Test("Two separate purchases both reduce the balance")
    func twoSeparatePurchases() throws {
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
