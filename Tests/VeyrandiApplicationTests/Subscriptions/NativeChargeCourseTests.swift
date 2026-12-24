import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Native charge course")
struct NativeChargeCourseTests {
    private let subscriptions: NativeSubscriptionPlanFixture

    init() throws { subscriptions = try NativeSubscriptionPlanFixture() }

    @Test("A subscription keeps the true dates and the price of each charge")
    func subscription() throws {
        let start = try subscriptions.day(2026, 9, 24)
        let end = try subscriptions.day(2027, 12, 31)
        let raise = try subscriptions.day(2026, 12, 1)
        let plan = try subscriptions.plan(
            "Music", .monthly(every: 1, day: 24), anchor: start, through: end,
            prices: [
                .init(first: start, last: try raise.adding(days: -1), amount: "10"),
                .init(first: raise, last: end, amount: "12"),
            ])
        let today = try subscriptions.day(2026, 11, 4)
        let october = try subscriptions.day(2026, 10, 24)
        let course = try NativeChargeCourse.evaluate(plan, unpaid: [october], on: today)
        #expect(course.past.map(\.date) == [start, october])
        #expect(course.past.map(\.kind) == [.past, .open])
        #expect(course.planned.count == NativeChargeCourse.plannedLimit)
        #expect(
            course.planned.prefix(2).map(\.amount) == [try subscriptions.money("10"), try subscriptions.money("12")])
        #expect(course.cycle?.passed == 11)
        #expect(course.cycle?.whole == 31)
    }

    @Test("A charge of today is the next charge until its payment is recorded")
    func chargeOfToday() throws {
        let start = try subscriptions.day(2026, 9, 24)
        let plan = try subscriptions.steady(
            "Music", .monthly(every: 1, day: 24), "10", through: subscriptions.day(2027, 12, 31))
        let today = try subscriptions.day(2026, 10, 24)
        for unpaid in [nil, Set([today])] {
            let course = try NativeChargeCourse.evaluate(plan, unpaid: unpaid, on: today)
            #expect(course.planned.first?.date == today)
            #expect(course.cycle?.passed == course.cycle?.whole)
        }
        let paid = try NativeChargeCourse.evaluate(plan, unpaid: [start], on: today)
        #expect(paid.past.map(\.kind) == [.open, .past])
        #expect(paid.planned.first?.date == (try subscriptions.day(2026, 11, 24)))
    }

    @Test("Before the first charge the cycle counts back from the next charge")
    func cycleBeforeTheFirstCharge() throws {
        let plan = try subscriptions.steady(
            "Music", .monthly(every: 1, day: 24), "10", through: subscriptions.day(2027, 12, 31))
        let course = try NativeChargeCourse.evaluate(plan, unpaid: nil, on: subscriptions.day(2026, 9, 14))
        #expect(course.past.isEmpty)
        #expect(course.cycle?.passed == 20)
        #expect(course.cycle?.whole == 30)
        #expect(course.period.start == (try subscriptions.day(2026, 9, 14)))
        let once = try NativeChargeCourse(
            past: [], planned: [.init(date: subscriptions.day(2026, 9, 24), amount: nil, kind: .planned)],
            today: subscriptions.day(2026, 9, 14))
        #expect(once.cycle == nil)
    }

    @Test("A paused month has no charge, and an ended plan has no cycle")
    func pausedAndEnded() throws {
        let start = try subscriptions.day(2026, 9, 24)
        let end = try subscriptions.day(2026, 12, 31)
        let pause = try FinancialDateRange(
            start: subscriptions.day(2026, 10, 1), end: subscriptions.day(2026, 10, 31))
        let plan = try subscriptions.plan(
            "Music", .monthly(every: 1, day: 24), anchor: start, through: end,
            prices: [.init(first: start, last: end, amount: "10")], pauses: [pause])
        let paused = try NativeChargeCourse.evaluate(plan, unpaid: nil, on: subscriptions.day(2026, 10, 2))
        #expect(paused.planned.first?.date == (try subscriptions.day(2026, 11, 24)))
        let ended = try #require(NativeChargeCourse.value(plan, on: subscriptions.day(2027, 1, 5)))
        #expect(ended.planned.isEmpty)
        #expect(ended.cycle == nil)
    }

    @Test("The cycle skips a skipped charge and an early payment")
    func cycleWithoutSkipped() throws {
        let day = { (month: Int, day: Int) in try FinancialDate(year: 2026, month: month, day: day) }
        for kind in [NativeChargeCourse.Kind.skipped, .past] {
            let course = try NativeChargeCourse(
                past: [.init(date: day(10, 1), amount: nil, kind: .past)],
                planned: [
                    .init(date: day(11, 1), amount: nil, kind: kind),
                    .init(date: day(12, 1), amount: nil, kind: .planned),
                ], today: day(10, 15))
            #expect(course.cycle?.passed == 14)
            #expect(course.cycle?.whole == 61)
        }
        let skipped = try NativeChargeCourse(
            past: [
                .init(date: day(9, 1), amount: nil, kind: .past), .init(date: day(10, 1), amount: nil, kind: .skipped),
            ],
            planned: [.init(date: day(11, 1), amount: nil, kind: .planned)], today: day(10, 15))
        #expect(skipped.cycle?.whole == 61)
    }

    @Test("A cycle of five years keeps its next charge")
    func longCycle() throws {
        let start = try subscriptions.day(2026, 9, 24)
        let plan = try subscriptions.steady(
            "Domain", .yearly(every: 5, month: 9, day: 24), "50", through: subscriptions.day(2036, 9, 30))
        let course = try NativeChargeCourse.evaluate(plan, unpaid: nil, on: subscriptions.day(2026, 10, 1))
        #expect(course.past.map(\.date) == [start])
        #expect(course.planned.map(\.date) == [try subscriptions.day(2031, 9, 24)])
    }

    @Test("A long cycle before its first charge has the length of the next period")
    func longCycleBeforeTheFirstCharge() throws {
        let plan = try subscriptions.steady(
            "Domain", .yearly(every: 5, month: 9, day: 24), "50", through: subscriptions.day(2036, 9, 30))
        let course = try NativeChargeCourse.evaluate(plan, unpaid: nil, on: subscriptions.day(2026, 9, 14))
        #expect(course.past.isEmpty)
        #expect(course.cycle?.whole == 1826)
        #expect(course.cycle?.passed == 1816)
    }

    @Test("Two charges on one date count as one date of the cycle")
    func twoChargesOnOneDate() throws {
        let day = { try subscriptions.day(2026, $0, $1) }
        let course = try NativeChargeCourse(
            past: [],
            planned: [
                .init(date: day(11, 1), amount: nil, kind: .planned),
                .init(date: day(11, 1), amount: nil, kind: .planned),
                .init(date: day(12, 1), amount: nil, kind: .planned),
            ], today: day(10, 20))
        #expect(course.cycle?.whole == 30)
        #expect(course.cycle?.passed == 18)
    }

    @Test("A repeating payment marks the overdue payment and moves past a pause")
    func repeating() throws {
        let fixture = try NativeEntryFixture()
        var book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let input = try NativeRepeatingPaymentInput(
            spaceID: fixture.space, name: "Rent", amount: Money("40", currency: .eur), isEstimate: false,
            account: .init(spaceID: fixture.space, id: fixture.sourceUnit.id), category: nil, note: nil,
            schedule: .monthly(every: 1, day: 1), missingDay: .lastValidDay,
            start: FinancialDate(year: 2026, month: 10, day: 1), timeZoneIdentifier: "UTC")
        let first = fixture.instant.addingTimeInterval(60)
        book = try book.applying(
            NativeOccurrenceCommands.save(
                input, read: fixture.read(book),
                stamp: .init(operationID: UUID(), deviceID: fixture.device, instant: first)
            ).command, at: first
        ).book
        let today = try FinancialDate(year: 2026, month: 10, day: 15)
        let course = try #require(try NativeChargeCourse.evaluate(in: book, on: today)[input.id])
        #expect(course.past.map(\.kind) == [.open])
        #expect(course.planned.first?.date == (try FinancialDate(year: 2026, month: 11, day: 1)))
        #expect(course.cycle?.passed == 14)

        let second = first.addingTimeInterval(60)
        book = try book.applying(
            NativeOccurrenceCommands.pause(
                input.id, from: FinancialDate(year: 2026, month: 11, day: 1),
                through: FinancialDate(year: 2026, month: 12, day: 31), read: fixture.read(book),
                stamp: .init(operationID: UUID(), deviceID: fixture.device, instant: second)
            ).command, at: second
        ).book
        let paused = NativeChargeCourse.courses(in: book, on: today)[input.id]
        #expect(paused?.planned.first?.date == (try FinancialDate(year: 2027, month: 1, day: 1)))
        #expect(NativeChargeCourse.courses(in: nil, on: today).isEmpty)
    }
}
