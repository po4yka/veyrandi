import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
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
        #expect(renderer.hours(point, on: day) == 6)
        #expect(renderer.text(point, on: day, as: .cost)?.shown == "6 h")
        let hidden = FigureRenderer(selected: true, lifeTime: time, hidden: true, locale: Fixture.english)
        #expect(hidden.hours(point, on: day) == nil)
    }
}
