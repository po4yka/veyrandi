#if DEBUG
    import Testing
    @testable import VeyrandiUI

    @Suite("Life-time threads (docs/design/life-time-threads.md)")
    struct LumenLabThreadMathTests {
        private static let parts = [6.0, 3.2, 1.3, 0.8, 1.1]

        @Test("The work days of a month split into costs and days that stay")
        func workMonth() {
            let month = LumenLabWorkMonth(earned: 21, parts: Self.parts)
            #expect(abs(month.spent - 12.4) < 1e-9)
            #expect(abs(month.left - 8.6) < 1e-9)
            #expect(month.over == 0)
            #expect(month.passes == 21)
            #expect(month.firstOwnDay == 13)
            #expect(month.part(at: 0.5) == 0)
            #expect(month.part(inPass: 7) == 1)
            #expect(month.part(inPass: 20) == nil)
        }

        @Test("The first own day does not depend on the order of the costs")
        func ownDayOrder() {
            #expect(LumenLabWorkMonth(earned: 21, parts: Self.parts.reversed()).firstOwnDay == 13)
            #expect(LumenLabWorkMonth(earned: 21, parts: [6, 3, 1]).firstOwnDay == 11)
        }

        @Test("A month with more spending than income has extra days and no own day")
        func overspent() {
            let month = LumenLabWorkMonth(earned: 10, parts: Self.parts)
            #expect(abs(month.over - 2.4) < 1e-9)
            #expect(month.left == 0)
            #expect(month.passes == 13)
            #expect(month.firstOwnDay == nil)
        }

        @Test("A month with no income shows the costs only")
        func noIncome() {
            let month = LumenLabWorkMonth(earned: nil, parts: Self.parts)
            #expect(month.over == 0)
            #expect(month.left == 0)
            #expect(month.firstOwnDay == nil)
        }

        @Test("A long month draws one pass for each work week")
        func longMonth() {
            let month = LumenLabWorkMonth(earned: 100, parts: [20, 10])
            #expect(month.pass == 5)
            #expect(month.passes == 20)
            #expect(month.part(inPass: 4) == 1)
        }

        @Test("A promise counts only the months to its end")
        func promises() {
            let rent = LumenLabPromise(days: 6, term: .open)
            let loan = LumenLabPromise(days: 1.5, term: .until(month: 8))
            let insurance = LumenLabPromise(days: 2, term: .once(month: 5))
            #expect(rent.total == 72)
            #expect(loan.total == 12)
            #expect(insurance.total == 2)
            #expect([rent, loan, insurance].map(\.threads) == [6, 2, 2])
            #expect(LumenLabPromise.load([rent, loan, insurance], month: 5) == 9.5)
            #expect(LumenLabPromise.load([rent, loan, insurance], month: 9) == 6)
        }

        @Test("The work time for each day falls as the thing stays")
        func thing() {
            let coat = LumenLabThingTime(minutes: 1440, days: 732)
            #expect(coat.minutes(on: 1) == 1440)
            #expect(coat.minutes(on: 30) == 48)
            #expect(coat.today.rounded() == 2)
            #expect(coat.fine == 1440)
            #expect(coat.end == 1440)
            #expect(LumenLabThingTime(minutes: 5400, days: 111).end == 222)
            #expect(LumenLabThingTime(minutes: 480, days: 1).end == 30)
            #expect(LumenLabThingTime(minutes: 90, days: 1056).end == 1056)
            #expect(coat.thickness(on: 1) == 1)
            #expect(coat.thickness(on: 1440) == 0)
            #expect(coat.thickness(on: 30) > coat.thickness(on: 365))
            #expect(abs(coat.day(at: coat.place(of: 365)) - 365) < 1e-6)
        }

        @Test("A cheap or new thing keeps finite places", arguments: [(0.5, 1), (90.0, 1), (90.0, 4000)])
        func thingEdges(minutes: Double, days: Int) {
            let thing = LumenLabThingTime(minutes: minutes, days: days)
            for day in [0.0, 1, Double(days), 1e6] {
                #expect((0...1).contains(thing.place(of: day)))
                #expect((0...1).contains(thing.thickness(on: day)))
            }
        }
    }
#endif
