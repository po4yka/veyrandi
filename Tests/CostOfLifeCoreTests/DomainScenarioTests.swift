import CostOfLifeCore
import Testing

struct DomainScenarioTests {
    @Test("Opening example excludes earlier activity and future actuals until their cutoff")
    func approvedOpeningExample() throws {
        let fixture = try LedgerFixture()
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("100", currency: .eur),
            date: FinancialDate(year: 2026, month: 10, day: 1))
        let events = [
            try fixture.expense("20", date: FinancialDate(year: 2026, month: 9, day: 30)),
            try fixture.expense("25", date: FinancialDate(year: 2026, month: 10, day: 5)),
        ]
        #expect(
            try LedgerBalance.asOf(FinancialDate(year: 2026, month: 10, day: 3), opening: opening, events: events)
                == .anchored(Money("100", currency: .eur)))
        #expect(
            try LedgerBalance.asOf(FinancialDate(year: 2026, month: 10, day: 5), opening: opening, events: events)
                == .anchored(Money("75", currency: .eur)))
        #expect(
            try LedgerBalance.asOf(FinancialDate(year: 2026, month: 9, day: 30), opening: opening, events: events)
                == .unknownBeforeOpening)
    }
}
