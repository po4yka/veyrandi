import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeLifeTimeDatedPartsTests {
    private let fixture: NativePurchaseFixture
    private let time: NativeLifeTime

    init() throws {
        fixture = try NativePurchaseFixture()
        let low = try PayDefinition(basis: .hourly(Money("10", currency: .eur)), adjustments: PayAdjustments())
        let high = try PayDefinition(basis: .hourly(Money("20", currency: .eur)), adjustments: PayAdjustments())
        let job = NativeJob(
            name: "Cafe", currency: .eur,
            terms: [
                NativeJobTerms(starts: try FinancialDate(year: 2026, month: 1, day: 1), definition: low),
                NativeJobTerms(starts: try FinancialDate(year: 2026, month: 2, day: 1), definition: high),
            ], createdAt: fixture.entry.instant)
        time = try #require(NativeLifeTime(settings: .init(payJob: job.id), jobs: [job], rates: nil))
    }

    private func hours(_ value: String) throws -> ExactRational { ExactRational(try ExactDecimal(value)) }

    private func refundedBook() throws -> LedgerBook {
        let (book, ids) = try fixture.book([
            .init(amount: "120", day: fixture.day(1, 10), category: fixture.shopping),
            .init(amount: "120", day: fixture.day(2, 6), category: fixture.shopping),
        ])
        let purchase = try #require(book.events.first { $0.id == ids[0] })
        let refunded = try fixture.day(2, 5)
        let command = try NativePurchaseRefund.prepare(
            of: purchase, amount: fixture.money("120"), on: refunded, read: fixture.entry.read(book),
            stamp: (fixture.entry.device, fixture.entry.instant),
            allocations: [
                try .init(
                    purchase: ids[0], received: fixture.money("120"), coveredAmount: fixture.money("120"),
                    on: refunded)
            ])
        return try book.applying(command, at: fixture.entry.instant).book
    }

    private func report(_ book: LedgerBook, from start: FinancialDate, to end: FinancialDate) throws
        -> FinancialReport
    {
        let result = try NativeFinancialReport.calculate(
            read: fixture.entry.read(book), query: .init(period: FinancialDateRange(start: start, end: end)),
            cutoff: end, reportingCurrency: .eur)
        return try #require(result.value)
    }

    private func spent(_ parts: [NativeLifeTimePart], in range: FinancialDateRange) -> ExactRational? {
        time.flow(parts.filter { range.contains($0.date) }).expense
    }

    @Test("A linked refund stays in the month of the refund at the pay of its purchase")
    func month() throws {
        let book = try refundedBook()
        let february = try FinancialDateRange(start: fixture.day(2, 1), end: fixture.day(2, 28))
        let life = NativeLifeTimeReportParts(report: try report(book, from: february.start, to: february.end))
        let refund = try #require(life.parts.first { $0.kind == .refund })
        #expect(refund.date == (try fixture.day(2, 5)))
        #expect(refund.valuation == (try fixture.day(1, 10)))
        #expect(try spent(life.parts, in: february) == hours("-6"))
        #expect(try time.expense(life)?.expense == hours("-6"))
    }

    @Test("A linked refund stays in its day at the pay of its purchase")
    func day() throws {
        let book = try refundedBook()
        let calendar = try NativeCalendarCalculation.make(
            report: report(book, from: fixture.day(2, 1), to: fixture.day(2, 28)),
            month: NativeStoryMonth(year: 2026, month: 2), today: fixture.day(2, 28), firstWeekday: 2)
        let refundDay = try #require(calendar.days.first { $0.date == (try fixture.day(2, 5)) })
        let purchaseDay = try #require(calendar.days.first { $0.date == (try fixture.day(2, 6)) })
        #expect(try time.expense(refundDay.life)?.expense == hours("-12"))
        #expect(try time.expense(purchaseDay.life)?.expense == hours("6"))
    }

    @Test("A period of a longer report keeps a linked refund in the period of the refund")
    func analyticsPeriod() throws {
        let book = try refundedBook()
        let life = NativeLifeTimeReportParts(report: try report(book, from: fixture.day(1, 1), to: fixture.day(2, 28)))
        let january = try FinancialDateRange(start: fixture.day(1, 1), end: fixture.day(1, 31))
        let february = try FinancialDateRange(start: fixture.day(2, 1), end: fixture.day(2, 28))
        #expect(try spent(life.parts, in: january) == hours("12"))
        #expect(try spent(life.parts, in: february) == hours("-6"))
        #expect(try time.expense(life)?.expense == hours("6"))
    }

    @Test("A story week holds a linked refund by its whole date and keeps a negative net")
    func storyWeek() throws {
        let book = try refundedBook()
        let february = try report(book, from: fixture.day(2, 1), to: fixture.day(2, 28))
        let story = try NativeMonthStoryCalculation.make(report: february, today: fixture.day(2, 28))
        let first = try #require(story.weeks.first)
        #expect(first.dates == (try FinancialDateRange(start: fixture.day(2, 1), end: fixture.day(2, 7))))
        let life = NativeLifeTimeReportParts(report: february)
        #expect(try spent(life.parts, in: first.dates) == hours("-6"))
        #expect(try spent(life.parts, in: story.weeks[1].dates) == hours("0"))
    }

    @Test("A challenge reverses the time of the refund lots of its own category")
    func challenge() throws {
        let (book, ids) = try fixture.book([
            .init(amount: "40", day: fixture.day(1, 15), category: fixture.shopping),
            .init(amount: "60", day: fixture.day(2, 15), category: fixture.eatingOut),
            .init(amount: "60", day: fixture.day(3, 10), category: fixture.eatingOut),
        ])
        let first = try #require(book.events.first { $0.id == ids[0] })
        let refunded = try fixture.day(3, 15)
        let command = try NativePurchaseRefund.prepare(
            of: first, amount: fixture.money("100"),
            parts: [
                .init(amount: fixture.money("70"), category: .init(spaceID: fixture.space, id: fixture.shopping.id)),
                .init(amount: fixture.money("30"), category: .init(spaceID: fixture.space, id: fixture.eatingOut.id)),
            ],
            on: refunded, read: fixture.entry.read(book), stamp: (fixture.entry.device, fixture.entry.instant),
            allocations: [
                try .init(
                    purchase: ids[0], received: fixture.money("40"), coveredAmount: fixture.money("40"), on: refunded),
                try .init(
                    purchase: ids[1], received: fixture.money("60"), coveredAmount: fixture.money("60"), on: refunded),
            ])
        let updated = try book.applying(command, at: fixture.entry.instant).book
        let challenge = try NativeSpendingChallenge(
            name: "Less eating out", period: .init(start: fixture.day(3, 1), end: fixture.day(3, 31)),
            categories: [fixture.eatingOut.id], allowance: fixture.money("100"))
        let result = try #require(
            NativeChallenges.time(challenge, ledger: updated, today: fixture.day(3, 20), over: false, in: time))
        #expect(try result.spent == hours("1.5"))
        #expect(try result.left == hours("3.5"))
    }
}

struct NativeBudgetRefundTimeTests {
    @Test("A budget period keeps a linked refund in the period of the refund at the pay of its purchase")
    func budgetPeriod() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: "400")
        let purchase = try fixture.expense("120.00", 9, 10)
        let read = try fixture.read(plan, [purchase, try fixture.expense("120.00", 10, 6)])
        let refunded = try fixture.day(10, 5)
        let euros = try Money("120.00", currency: .eur)
        let command = try NativePurchaseRefund.prepare(
            of: purchase, amount: euros, on: refunded, read: read, stamp: (UUID(), fixture.instant),
            allocations: [try .init(purchase: purchase.id, received: euros, coveredAmount: euros, on: refunded)])
        let refundedRead = try fixture.read(plan, try read.ledger.applying(command, at: fixture.instant).book.events)
        let low = try PayDefinition(basis: .hourly(Money("10", currency: .eur)), adjustments: PayAdjustments())
        let high = try PayDefinition(basis: .hourly(Money("20", currency: .eur)), adjustments: PayAdjustments())
        let job = NativeJob(
            name: "Cafe", currency: .eur,
            terms: [
                NativeJobTerms(starts: try fixture.day(1, 1), definition: low),
                NativeJobTerms(starts: try fixture.day(10, 1), definition: high),
            ], createdAt: fixture.instant)
        let time = try #require(NativeLifeTime(settings: .init(payJob: job.id), jobs: [job], rates: nil))
        let today = try fixture.day(10, 24)
        let hours = { (value: String) in ExactRational(try ExactDecimal(value)) }

        let october = try fixture.period(plan, 10)
        let pace = try NativeBudgetPace.make(plan: plan, period: october, read: refundedRead, today: today)
        let paced = try #require(pace.time(in: time, today: today))
        #expect(try paced.limit == hours("20"))
        #expect(try paced.spent == hours("-6"))
        #expect(try paced.left == hours("26"))
        #expect(try paced.left(after: 4) == hours("32"))

        let calculations = try #require(
            try NativeBudgetAnalysis.evaluate(plan, read: refundedRead, cutoff: today, rates: []).calculation.value)
        let periods = NativeBudgetTime.periods(
            in: time,
            plan: plan, calculations: calculations, at: (refundedRead, today, []))
        #expect(periods[october.id]?.spent == paced.spent)
        let september = try #require(periods[try fixture.period(plan, 9).id])
        #expect(try september.spent == hours("12"))
        #expect(try september.left == hours("28"))
    }
}
