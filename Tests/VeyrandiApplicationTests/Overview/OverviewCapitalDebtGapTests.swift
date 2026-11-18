import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

/// X6: one debt that cannot be evaluated does not fail the whole Overview capital read.
struct OverviewCapitalDebtGapTests {
    @Test func aDebtThatCannotBeEvaluatedIsARowWithoutAValue() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let day = scenario.fixture.day
        // More than 36600 days before the cutoff, so the debt engine refuses the horizon.
        let old = try scenario.debt(
            "Old loan", principal: "100", opened: FinancialDate(year: 1900, month: 1, day: 1))
        let card = try scenario.debt("Card", principal: "50")
        let query = try NativeOverviewQuery(
            period: .init(start: day, end: day), today: day, firstWeekday: 2, reportingCurrency: .eur, rates: [],
            valuationInstant: scenario.fixture.instant, timeZone: TimeZone(identifier: "UTC") ?? .gmt)
        let read = try NativeOverviewCapitalSources.capture(read: scenario.read, query: query, cutoff: day)
        #expect(read.debts[old] == .some(nil))
        #expect((read.debts[card] ?? nil) != nil)
        let row = try #require(read.rows.first { $0.id == "debt:\(old.rawValue)" })
        #expect(row.signed == nil)
        #expect(!row.signKnown)
        #expect(read.netWorth == nil)
        #expect(read.liabilities == nil)
    }
}
