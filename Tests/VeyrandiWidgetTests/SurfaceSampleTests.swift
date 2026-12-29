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

    @Test func theExtensionCarriesTheMarksOfTheServices() throws {
        let marks = Set(NativeServiceCatalog.all.compactMap(\.mark))
        #expect(marks.count >= 300)
        #expect(marks.allSatisfy { ServiceMarks.outline($0) != nil })
        #expect(ServiceMarks.outline(NativeServiceGlyph.letterFrame) != nil)
    }

    @Test func hidesEveryAmountWhenAsked() throws {
        let moment = try Date("2026-02-10T12:00:00Z", strategy: .iso8601)
        let budget = try #require(
            content(SurfaceSample.snapshot(on: moment, localeIdentifier: "ru_RU", hidden: true))?.budgets.first)
        #expect(budget.remaining == nil && budget.limit == nil && budget.cumulative.isEmpty)
        #expect(budget.period.end.day == 28)
    }

    @Test(arguments: [("ru_RU", "RUB", 100), ("ja_JP", "JPY", 100), ("de_DE", "EUR", 1), ("en_US", "USD", 1)])
    func scalesTheAmountsToTheCurrency(locale: String, code: String, scale: Int) throws {
        let moment = try Date("2026-12-20T12:00:00Z", strategy: .iso8601)
        let content = try #require(content(SurfaceSample.snapshot(on: moment, localeIdentifier: locale)))
        let budget = try #require(content.budgets.first)
        let limit = try #require(budget.limit?.money), spent = try #require(budget.spent?.money)
        let remaining = try #require(budget.remaining?.money)
        #expect(limit.currency.code == code)
        #expect(limit.amount.decimalValue == Decimal(400 * scale))
        #expect(limit.amount.decimalValue == spent.amount.decimalValue + remaining.amount.decimalValue)
        #expect(budget.evenPace.last == Double(400 * scale))
        #expect(content.netWorth?.trend.last == Double(5_059 * scale))
        #expect(content.upcoming.items.last?.amount?.money.amount.decimalValue == Decimal(650 * scale))
    }
}
