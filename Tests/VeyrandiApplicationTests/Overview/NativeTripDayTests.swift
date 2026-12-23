import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Amount available today of a trip")
struct NativeTripDayTests {
    let fixture: NativePurchaseFixture

    init() throws { fixture = try NativePurchaseFixture() }

    func trip(_ budget: String = "300.00", links: Set<UUID> = [], closed: Bool = false) throws -> NativeOverviewTrip {
        try NativeOverviewTrip(
            definition: .init(
                name: "Lisbon", dates: .init(start: try fixture.day(9, 26), end: try fixture.day(9, 28)),
                budget: try fixture.money(budget)),
            linkedEventIDs: links, isClosed: closed)
    }

    func project(
        _ rows: [NativePurchaseFixture.Row], budget: String = "300.00", closed: Bool = false, on day: Int = 26,
        rates: [ExchangeRateBasis] = []
    ) throws -> NativeOverviewTripProjection {
        let (book, events) = try fixture.book(rows)
        return try NativeOverviewTripProjection.calculate(
            trip: try trip(budget, links: Set(events.map(\.rawValue)), closed: closed),
            read: try fixture.entry.read(book), today: try fixture.day(9, day), rates: rates)
    }

    func day(_ available: String, over: String? = nil, later: String?) throws -> NativeTripDay {
        .init(
            available: try fixture.money(available), over: try over.map(fixture.money),
            later: try later.map(fixture.money))
    }

    @Test("The records of today lower today only while they fit in its amount")
    func insideTheAmount() throws {
        let spent = try project([.init(amount: "40.00", day: fixture.day(9, 26))])
        #expect(spent.day == (try day("60.00", later: "100.00")))
        #expect(spent.spent?.money == (try fixture.money("40.00")))
    }

    @Test("A day over its amount lowers all later days equally")
    func overTheAmount() throws {
        let rows = [NativePurchaseFixture.Row(amount: "160.00", day: try fixture.day(9, 26))]
        #expect(try project(rows).day == day("0.00", over: "60.00", later: "70.00"))
        #expect(try project(rows, on: 27).day == day("70.00", later: "70.00"))
    }

    @Test("Records before the trip lower each day, and a refund of today adds to today")
    func earlierRecordsAndRefunds() throws {
        let rows = [
            NativePurchaseFixture.Row(amount: "90.00", day: try fixture.day(9, 10)),
            .init(amount: "30.00", day: try fixture.day(9, 26)),
            .init(amount: "10.00", day: try fixture.day(9, 26), purpose: .refund),
        ]
        #expect(try project(rows).day == day("50.00", later: "70.00"))
    }

    @Test("A repeating division stays exact until each shown amount rounds once")
    func repeatingDivision() throws {
        #expect(try project([], budget: "100.00").day == day("33.33", later: "33.33"))
        let cent = [NativePurchaseFixture.Row(amount: "0.01", day: try fixture.day(9, 26))]
        #expect(try project(cent, budget: "200.00").day == day("66.66", later: "66.67"))
    }

    @Test("The last day has no later amount and gives all that is left")
    func lastDay() throws {
        let rows = [NativePurchaseFixture.Row(amount: "160.00", day: try fixture.day(9, 26))]
        #expect(try project(rows, on: 28).day == day("140.00", later: nil))
    }

    @Test("A trip over its budget gives zero, and a refund gives no more than the amount left")
    func overTheBudget() throws {
        var rows = [
            NativePurchaseFixture.Row(amount: "320.00", day: try fixture.day(9, 26)),
            .init(amount: "5.00", day: try fixture.day(9, 27)),
        ]
        #expect(try project(rows, on: 27).day == day("0.00", over: "5.00", later: "0.00"))
        rows[1] = .init(amount: "50.00", day: try fixture.day(9, 27), purpose: .refund)
        #expect(try project(rows, on: 27).day == day("30.00", later: "0.00"))
    }

    @Test("No amount before the trip, after it, when it is closed, or with no budget")
    func noAmount() throws {
        #expect(try project([], on: 25).day == nil)
        #expect(try project([], on: 29).day == nil)
        #expect(try project([], closed: true).day == nil)
        #expect(try project([], budget: "0.00").day == nil)
    }

    @Test("A record with no rate gives no amount, and a rate marks the amount as an estimate")
    func conversion() throws {
        let rows = [NativePurchaseFixture.Row(amount: "50.00", day: try fixture.day(9, 26), currency: .usd)]
        let missing = try project(rows)
        #expect(missing.day == nil)
        #expect(missing.spent == nil)
        let converted = try project(
            rows, rates: [fixture.rate(.usd, .eur, "0.5", on: fixture.day(9, 26))])
        #expect(converted.day == (try day("75.00", later: "100.00")))
        #expect(converted.isEstimated)
    }

    func compare(
        _ rows: [NativePurchaseFixture.Row], budget: String = "300.00", on day: Int = 26, even: Set<Int> = []
    ) throws -> (projection: NativeOverviewTripProjection, ids: [UUID]) {
        let (book, events) = try fixture.book(rows)
        let ids = events.map(\.rawValue)
        let trip = try trip(budget, links: Set(ids)).with(evenExpenseIDs: Set(even.map { ids[$0] }))
        return (
            try NativeOverviewTripProjection.calculate(
                trip: trip, read: try fixture.entry.read(book), today: try fixture.day(9, day)), ids
        )
    }

    @Test("A large expense compares today only with an even part for each day left")
    func largeExpense() throws {
        let rows = [NativePurchaseFixture.Row(amount: "160.00", day: try fixture.day(9, 26))]
        let (open, ids) = try compare(rows)
        let expense = try #require(open.largeExpenses.first)
        #expect(open.largeExpenses.count == 1)
        #expect(expense.id == ids[0])
        #expect(expense.amount == (try fixture.money("160.00")))
        #expect(!expense.isEven)
        #expect(expense.before == (try day("100.00", later: "100.00")))
        #expect(expense.todayOnly == (try day("0.00", over: "60.00", later: "70.00")))
        #expect(expense.evenly == (try day("46.67", later: "46.67")))
        #expect(open.day == expense.todayOnly)

        let even = try compare(rows, even: [0]).projection
        #expect(even.day == expense.evenly)
        #expect(even.spent == open.spent)
        #expect(even.largeExpenses.first?.isEven == true)
        #expect(even.largeExpenses.first?.before == expense.before)
        #expect(even.largeExpenses.first?.todayOnly == expense.todayOnly)
        #expect(try compare(rows, on: 27, even: [0]).projection.day == compare(rows, on: 27).projection.day)
    }

    @Test("Other records of today use the even amount in full")
    func recordsAfterAnEvenChoice() throws {
        let rows = [
            NativePurchaseFixture.Row(amount: "160.00", day: try fixture.day(9, 26)),
            .init(amount: "10.00", day: try fixture.day(9, 26)),
        ]
        #expect(try compare(rows, even: [0]).projection.day == day("36.67", later: "46.67"))
        #expect(try compare(rows).projection.day == day("0.00", over: "70.00", later: "65.00"))
    }

    @Test("Two large expenses keep separate choices")
    func twoLargeExpenses() throws {
        let rows = [
            NativePurchaseFixture.Row(amount: "120.00", day: try fixture.day(9, 26)),
            .init(amount: "90.00", day: try fixture.day(9, 26)),
        ]
        #expect(try compare(rows).projection.largeExpenses.map(\.amount) == [fixture.money("120.00")])
        let even = try compare(rows, even: [0]).projection
        #expect(even.day == (try day("0.00", over: "30.00", later: "45.00")))
        #expect(even.largeExpenses.map(\.isEven) == [true, false])
        #expect(try compare(rows, even: [0, 1]).projection.day == day("30.00", later: "30.00"))
    }

    @Test("The comparison stays when other records use up today")
    func otherRecordsUseUpToday() throws {
        let rows = [
            NativePurchaseFixture.Row(amount: "160.00", day: try fixture.day(9, 26)),
            .init(amount: "50.00", day: try fixture.day(9, 26)),
        ]
        let expense = try #require(try compare(rows).projection.largeExpenses.first)
        #expect(expense.todayOnly == (try day("0.00", over: "110.00", later: "45.00")))
        #expect(expense.evenly == (try day("0.00", over: "3.33", later: "45.00")))
    }

    @Test("A refund of today lowers its own expense before the choice")
    func refundOfALargeExpense() throws {
        let (book, events) = try fixture.book([.init(amount: "160.00", day: try fixture.day(9, 26))])
        let purchase = try #require(book.events.first { $0.id == events[0] })
        for (amount, left) in [("160.00", "100.00"), ("40.00", "60.00")] {
            let prepared = try NativePurchaseRefund.prepare(
                of: purchase, amount: fixture.money(amount), on: fixture.day(9, 26),
                read: fixture.entry.read(book), stamp: (fixture.entry.device, fixture.entry.instant))
            let refunded = try book.applying(prepared, at: fixture.entry.instant).book
            let ids = Set(refunded.events.map(\.id.rawValue))
            let trip = try trip(links: ids).with(evenExpenseIDs: [purchase.id.rawValue])
            let projection = try NativeOverviewTripProjection.calculate(
                trip: trip, read: try fixture.entry.read(refunded), today: try fixture.day(9, 26))
            #expect(projection.day == (try day(left, later: left)))
            #expect(projection.largeExpenses.count == (amount == "40.00" ? 1 : 0))
        }
    }

    @Test("A stored choice has no effect when its expense is above the amount left")
    func evenExpenseAboveTheBudget() throws {
        let rows = [NativePurchaseFixture.Row(amount: "320.00", day: try fixture.day(9, 26))]
        #expect(try compare(rows, even: [0]).projection.day == day("0.00", over: "220.00", later: "0.00"))
    }

    @Test("No comparison for an expense inside the amount, on the last day, or above the amount left")
    func noComparison() throws {
        let inside = [NativePurchaseFixture.Row(amount: "100.00", day: try fixture.day(9, 26))]
        #expect(try compare(inside).projection.largeExpenses.isEmpty)
        let last = [NativePurchaseFixture.Row(amount: "250.00", day: try fixture.day(9, 28))]
        #expect(try compare(last, budget: "200.00", on: 28).projection.largeExpenses.isEmpty)
        let above = [NativePurchaseFixture.Row(amount: "320.00", day: try fixture.day(9, 26))]
        #expect(try compare(above).projection.largeExpenses.isEmpty)
    }

    @Test("The choice goes with its record")
    func storedChoice() throws {
        let (first, second) = (UUID(), UUID())
        let chosen = try #require(try trip(links: [first, second]).countingIfAvailable(first, evenly: true))
        #expect(chosen.evenExpenseIDs == [first])
        #expect(try chosen.with(isClosed: true).evenExpenseIDs == [first])
        #expect(try chosen.with(linkedEventIDs: [second]).evenExpenseIDs.isEmpty)
        #expect(chosen.countingIfAvailable(first, evenly: false)?.evenExpenseIDs.isEmpty == true)
        #expect(chosen.countingIfAvailable(UUID(), evenly: true)?.evenExpenseIDs == [first])
        #expect(throws: DomainValidationError.self) {
            _ = try NativeOverviewTrip(definition: chosen.definition, evenExpenseIDs: [first])
        }
    }
}
