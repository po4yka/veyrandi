import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Native purchase check goal delay")
struct NativePurchaseGoalDelayTests {
    let fixture: NativePurchaseFixture

    init() throws { fixture = try NativePurchaseFixture() }

    /// The book with one goal of 300.00 EUR named `name`, due on `deadline` or with no date.
    private func book(goal name: String, deadline: FinancialDate?) throws -> LedgerBook {
        let (book, _) = try fixture.book([])
        var input = NativeGoalInput(spaceID: fixture.space)
        input.name = name; input.currency = .eur; input.deadline = deadline
        let prepared = try NativeGoalPreparation.prepare(
            input, amount: fixture.money("300.00"), read: fixture.entry.read(book), deviceID: fixture.entry.device,
            at: fixture.entry.instant)
        return try book.applying(prepared.command, at: fixture.entry.instant).book
    }

    private func check(_ price: String, _ book: LedgerBook) throws -> NativePurchaseCheck {
        try NativePurchaseChecks.evaluate(
            .init(price: fixture.money(price)), read: fixture.entry.read(book), rates: [], book: NativePurchaseBook(),
            today: fixture.day(10, 31), commitments: Date())
    }

    @Test("Goal delay is the price over the goal saving rate a day, rounded up to whole days")
    func delay() throws {
        // 31 Oct to 29 Nov is 30 days, today included: 300.00 / 30 = 10.00 a day. 90.00 / 10.00 = 9 days.
        let book = try book(goal: "Bike", deadline: fixture.day(11, 29))
        let exact = try check("90.00", book)
        #expect(exact.goalDelay == .value(.init(goal: "Bike", days: 9, perDay: try fixture.money("10.00"))))
        // 95.00 / 10.00 = 9.5, rounded up to 10 days.
        let partial = try check("95.00", book)
        #expect(partial.goalDelay == .value(.init(goal: "Bike", days: 10, perDay: try fixture.money("10.00"))))
    }

    @Test("A chosen job gives the pay basis: 90.00 at 20.00 an hour less 10 percent is 18.00 net, so 5 hours")
    func jobPayBasis() throws {
        let (book, _) = try fixture.book([])
        func job(_ basis: PayBasis, reference: String? = nil) throws -> NativeJob {
            let terms = NativeJobTerms(
                starts: try fixture.day(1, 1),
                definition: try PayDefinition(
                    basis: basis, adjustments: PayAdjustments(userDeductionRate: ExactDecimal("0.1"))),
                referenceHours: try reference.map { try ExactDecimal($0) })
            return NativeJob(name: "Studio", currency: .eur, terms: [terms], createdAt: fixture.entry.instant)
        }
        func hours(_ job: NativeJob) throws -> NativeCheckLine<ExactDecimal> {
            var settings = NativePurchaseBook()
            // The chosen job wins over a typed rate.
            settings.settings.payPerHour = try fixture.money("9.00")
            return try NativePurchaseChecks.evaluate(
                .init(price: fixture.money("90.00"), payJob: job), read: fixture.entry.read(book), rates: [],
                book: settings, today: fixture.day(10, 31), commitments: Date()
            ).workHours
        }
        #expect(try hours(job(.hourly(fixture.money("20.00")))) == .value(try ExactDecimal("5")))
        // A fixed pay of 1800.00 for 160 stated hours is 11.25 an hour, 10.125 net: 90.00 / 10.125 is 8.9 hours.
        #expect(try hours(job(.fixed(fixture.money("1800.00")), reference: "160")) == .value(try ExactDecimal("8.9")))
        #expect(try hours(job(.fixed(fixture.money("1800.00")))) == .unavailable(.setPayBasis))
    }

    @Test("A goal without a date has no saving rate; with no goal the line names that")
    func unavailable() throws {
        let manual = try book(goal: "Bike", deadline: nil)
        #expect(try check("90.00", manual).goalDelay == .unavailable(.noSavingRate("Bike")))
        let (empty, _) = try fixture.book([])
        #expect(try check("90.00", empty).goalDelay == .unavailable(.noGoal))
    }
}
