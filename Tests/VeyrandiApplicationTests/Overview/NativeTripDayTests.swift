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
}
