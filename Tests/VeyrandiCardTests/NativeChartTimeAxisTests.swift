import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication
@testable import VeyrandiUI

@Suite("Chart time axis")
struct NativeChartTimeAxisTests {
    @Test("Axis of a daily chart")
    func dailyAxis() {
        let axis = NativeChartTimeAxis(largest: [2, -30, 10])
        #expect(axis.unit == .hours)
        #expect(axis.label(axis.plotted(30), locale: Fixture.english) == "30 h")
        let days = NativeChartTimeAxis(largest: [72, 6])
        #expect(days.unit == .days)
        #expect(days.plotted(72) == 3)
        #expect(days.label(days.plotted(36), locale: Fixture.english) == "1.5 d")
        let minutes = NativeChartTimeAxis(largest: [0.5])
        #expect(minutes.label(minutes.plotted(0.5), locale: Fixture.english) == "30 min")
        #expect(NativeChartTimeAxis(largest: []).unit == .hours)
        #expect(NativeChartTimeAxis(largest: [47.97]).unit == .days)
        #expect(NativeChartTimeAxis(largest: [0.995]).unit == .hours)
    }

    @Test("Readout of a point")
    func readout() throws {
        let day = try FinancialDate(year: 2026, month: 3, day: 10)
        let time = try #require(NativeLifeTime(settings: .init(payPerHour: Fixture.eur("20")), jobs: [], rates: nil))
        let renderer = FigureRenderer(selected: true, lifeTime: time, hidden: false, locale: Fixture.english)
        #expect(NativeChartTimeAxis(largest: [72, 6]).unit == .days)
        let point = try Money("120", currency: .eur)
        #expect(renderer.hours(point, on: day) == ExactRational(try ExactDecimal("6")))
        #expect(renderer.text(point, on: day, as: .cost)?.shown == "6 h")
        let hidden = FigureRenderer(selected: true, lifeTime: time, hidden: true, locale: Fixture.english)
        #expect(hidden.hours(point, on: day) == nil)
    }

    @Test("Axis labels round the exact decimal and the axis names its unit")
    func exactLabels() {
        let hours = NativeChartTimeAxis(largest: [1])
        #expect(hours.label(0.35, locale: Fixture.english) == "0.4 h")
        #expect(hours.label(0.15, locale: Fixture.english) == "0.2 h")
        #expect(hours.label(0.25, locale: Fixture.english) == "0.2 h")
        #expect(hours.unitName(locale: Fixture.english) == "Hours")
        #expect(hours.unitName(locale: Fixture.russian) == "Часы")
        #expect(NativeChartTimeAxis(largest: [72]).unitName(locale: Fixture.english) == "Days")
        #expect(NativeChartTimeAxis(largest: [0.0001]).unit == .minutes)
    }

    @Test("A chart point label uses the unit of its own value")
    func pointLabel() throws {
        let first = try FinancialDate(year: 2026, month: 3, day: 1)
        let second = try FinancialDate(year: 2026, month: 3, day: 5)
        let end = try FinancialDate(year: 2026, month: 3, day: 31)
        let time = try #require(NativeLifeTime(settings: .init(payPerHour: Fixture.eur("20")), jobs: [], rates: nil))
        let renderer = FigureRenderer(selected: true, lifeTime: time, hidden: false, locale: Fixture.english)
        let small = NativeSubscriptionPriceStep(
            start: first, end: second, amount: try Money("5", currency: .eur), isPlanned: false)
        let large = NativeSubscriptionPriceStep(
            start: second, end: end, amount: try Money("960", currency: .eur), isPlanned: false)
        let steps = NativeSubscriptionPriceSteps(currency: .eur, steps: [small, large], today: end, end: end)
        let prices = try #require(NativeSubscriptionPriceTime(steps: steps, figures: renderer))
        #expect(prices.label(small) == "15 min")
        #expect(prices.label(large) == "2 d")
    }
}
