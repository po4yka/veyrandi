import Testing

@testable import VeyrandiUI

@Suite("Threads of life time")
struct ThreadMathTests {
    private static let parts = [6.0, 3.2, 1.3, 0.8, 1.1]

    @Test("The work days of a month split into costs and days that stay")
    func workMonth() {
        let month = WorkThread(earned: 21, parts: Self.parts)
        #expect(month.spent == 12.4)
        #expect(abs(month.left - 8.6) < 1e-9)
        #expect(month.passes == 21)
        #expect(month.firstOwnDay == 13)
        #expect(month.spans.count == 6)
        #expect(month.days(of: 0) == 1...6)
        #expect(month.days(of: 1) == 7...10)
        #expect(month.days(of: 5) == 13...21)
    }

    @Test("A touch selects the cost or the free days under it")
    func touch() {
        let month = WorkThread(earned: 21, parts: Self.parts)
        #expect(month.span(at: 0) == 0)
        #expect(month.span(at: 7.5 / 21) == 1)
        #expect(month.span(at: 1) == 5)
        #expect(WorkThread(earned: nil, parts: [1.2]).span(at: 1) == 0)
        #expect(WorkThread(earned: nil, parts: []).span(at: 0.5) == nil)
        #expect(WorkThread(earned: 37.0 / 3, parts: [5]).span(at: 1) == 1)
        #expect(WorkThread(earned: nil, parts: [37.0 / 3]).span(at: 1) == 0)
    }

    @Test("The first own day does not depend on the order of the costs")
    func ownDayOrder() {
        #expect(WorkThread(earned: 21, parts: Self.parts.reversed()).firstOwnDay == 13)
        #expect(WorkThread(earned: 21, parts: [6, 3, 1]).firstOwnDay == 11)
        #expect(WorkThread(earned: 21, parts: [0.1, 0.2, 0.7]).firstOwnDay == 2)
        #expect(WorkThread(earned: 21, parts: [0.4]).firstOwnDay == nil)
    }

    @Test("A month with more spending than income has no own day")
    func overspent() {
        let month = WorkThread(earned: 10, parts: Self.parts)
        #expect(month.left == 0)
        #expect(month.length == 12.4)
        #expect(month.passes == 13)
        #expect(month.firstOwnDay == nil)
        #expect(month.spans.count == 5)
    }

    @Test("A long period draws one pass for each work week")
    func longPeriod() {
        let period = WorkThread(earned: 100, parts: [20, 10])
        #expect(period.pass == 5)
        #expect(period.passes == 20)
        #expect(period.span(at: 0.225) == 1)
        #expect(WorkThread(earned: 250, parts: []).pass == 5)
        #expect(WorkThread(earned: 311, parts: []).pass == 10)
        #expect(WorkThread(earned: 500_000, parts: [400_000]).passes <= 62)
    }

    @Test("Each thread of a promise runs through the months that hold it")
    func promises() {
        let loan = PromiseThread(months: [1.5, 1.5, 1.5, 0], end: 3)
        #expect(loan.threads == 2)
        #expect(loan.runs(ofThread: 0) == [.init(months: 0..<3, strength: 1)])
        #expect(loan.runs(ofThread: 1) == [.init(months: 0..<3, strength: 0.5)])
        let quarter = PromiseThread(months: [0, 2, 0, 0, 2], end: nil)
        #expect(
            quarter.runs(ofThread: 1) == [.init(months: 1..<2, strength: 1), .init(months: 4..<5, strength: 1)])
        #expect(PromiseThread(months: [0.2], end: nil).threads == 1)
        let planned = PromiseThread(months: [1.5, 1.5, 1.5, 0], end: nil)
        #expect(planned.runs(ofThread: 1).map(planned.continues) == [true])
        #expect(loan.runs(ofThread: 0).map(loan.continues) == [false])
        #expect(quarter.runs(ofThread: 1).map(quarter.continues) == [false, false])
    }

    @Test("A large promise draws one thread for more than one work day", arguments: [(24.0, 1.0), (25, 5), (121, 10)])
    func unit(most: Double, unit: Double) {
        #expect(PromiseThread.unit(most: most) == unit)
    }

    @Test("The work time for each day falls as the thing stays")
    func thing() {
        let coat = ThingThread(minutes: 1440, days: 732, ended: false)
        #expect(coat.minutes(on: 30) == 48)
        #expect(coat.today.rounded() == 2)
        #expect(coat.end == 1440)
        #expect(ThingThread(minutes: 5400, days: 111, ended: false).end == 222)
        #expect(ThingThread(minutes: 480, days: 1, ended: false).end == 30)
        #expect(ThingThread(minutes: 90, days: 1056, ended: false).end == 1056)
        #expect(ThingThread(minutes: 5400, days: 111, ended: true).end == 111)
        #expect(coat.thickness(on: 1) == 1)
        #expect(coat.thickness(on: 1440) == 0)
        #expect(coat.thickness(on: 30) > coat.thickness(on: 365))
        #expect(coat.day(at: coat.place(of: 365)) == 365)
    }

    @Test("A cheap or new thing keeps finite places", arguments: [(0.5, 1), (90.0, 1), (90.0, 4000)])
    func thingEdges(minutes: Double, days: Int) {
        for ended in [false, true] {
            let thing = ThingThread(minutes: minutes, days: days, ended: ended)
            for day in [0.0, 1, Double(days), 1e6] {
                #expect((0...1).contains(thing.place(of: day)))
                #expect((0...1).contains(thing.thickness(on: day)))
            }
        }
    }
}
