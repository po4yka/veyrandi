import Testing
import VeyrandiCore

/// A group total skips rows whose value or cash side is unknown. The group counts those rows, so a
/// caller can tell a complete total from a partial one.
@Suite struct FinancialReportGroupCoverageTests {
    private typealias Scenario = FinancialReportFlowCompletenessTests.Scenario

    private func groups(
        _ scenario: Scenario, _ events: [LedgerEvent], by grouping: FinancialReportGrouping
    ) throws -> [FinancialReportGroup] {
        let report = try #require(try scenario.report(events).value)
        return try report.grouped(by: grouping)
    }

    @Test func aGroupOfUnratedRowsCountsThemAsUnknown() throws {
        let scenario = try Scenario()
        let groups = try groups(scenario, [scenario.euro(.expense, day: 0)], by: .currency)
        let group = try #require(groups.first { $0.key == .currency(.eur) })
        #expect(group.rows.count == 1)
        #expect(group.unknownValueRows == 1)
        #expect(group.expenses.value == .zero)
    }

    @Test func aGroupWithAMissingCashRateCountsTheRow() throws {
        let scenario = try Scenario()
        let events = [try scenario.usdTransferIntoEuro(day: 0)]
        let groups = try groups(scenario, events, by: .purpose)
        let group = try #require(groups.first { $0.key == .purpose(.transferPrincipal) })
        #expect(group.unknownCashRows == 1)
        #expect(group.unknownValueRows == 0)
    }

    @Test func aCompleteGroupHasNoUnknownRows() throws {
        let scenario = try Scenario()
        let events = [try scenario.usd(.expense, "40", day: 0), try scenario.usd(.expense, "60", day: 0)]
        let groups = try groups(scenario, events, by: .day)
        let group = try #require(groups.first)
        #expect(group.rows.count == 2)
        #expect(group.unknownValueRows == 0)
        #expect(group.unknownCashRows == 0)
    }
}
