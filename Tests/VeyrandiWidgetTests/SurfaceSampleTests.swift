import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@Suite("Widget gallery sample")
struct SurfaceSampleTests {
    private func content(_ snapshot: SystemSurfaceSnapshot?) -> SystemSurfaceContent? {
        guard case .ready(let content) = snapshot?.state else { return nil }
        return content
    }

    @Test func showsTheBudgetOfTheCurrentMonthInTheCurrencyOfTheLanguage() throws {
        let moment = try Date("2026-12-31T12:00:00Z", strategy: .iso8601)
        let snapshot = SurfaceSample.snapshot(on: moment, localeIdentifier: "ja_JP")
        let budget = try #require(content(snapshot)?.budgets.first)
        #expect(content(snapshot)?.reportingCurrency == "JPY")
        #expect(budget.period.start.month == 12 && budget.period.end.day == 31)
        #expect(budget.remaining?.money.currency.code == "JPY")
        #expect(snapshot?.amountsHidden == false)
        #expect(snapshot?.lifeTime != nil)
    }

    @Test func hidesEveryAmountWhenAsked() throws {
        let moment = try Date("2026-02-10T12:00:00Z", strategy: .iso8601)
        let budget = try #require(
            content(SurfaceSample.snapshot(on: moment, localeIdentifier: "ru_RU", hidden: true))?.budgets.first)
        #expect(budget.remaining == nil && budget.limit == nil && budget.cumulative.isEmpty)
        #expect(budget.period.end.day == 28)
    }
}
