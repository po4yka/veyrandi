import Foundation
import Testing

@testable import VeyrandiCore

@Suite("Obligation calendar status")
struct ObligationCalendarStatusTests {
    let spaceID = SpaceID()

    func day(_ year: Int, _ month: Int, _ day: Int) throws -> FinancialDate {
        try FinancialDate(year: year, month: month, day: day)
    }

    func obligation() throws -> Obligation {
        try Obligation(
            metadata: RecordMetadata(spaceID: spaceID),
            terms: ObligationTerms(direction: .payable, due: Money("100", currency: .eur), dueDate: day(2024, 1, 1)))
    }

    func coverage(
        of obligation: Obligation, on component: ScopedReference<EventComponent>, amount: String,
        state: LifecycleState = .active
    ) throws -> PaidCoverage {
        let money = try Money(amount, currency: .eur)
        return try PaidCoverage(
            metadata: RecordMetadata.fixture(spaceID: spaceID, createdAt: Date(timeIntervalSince1970: 0), state: state),
            obligation: ScopedReference(spaceID: spaceID, id: obligation.id), actualComponent: component,
            amounts: CoverageAmounts(obligationMoney: money, actualMoney: money))
    }

    func component() -> ScopedReference<EventComponent> { ScopedReference(spaceID: spaceID, id: EntityID()) }

    @Test func futureCoverageLeavesTheObligationUnpaidButStillFitsTheActual() throws {
        let obligation = try obligation()
        let actual = component()
        let payment = try coverage(of: obligation, on: actual, amount: "60")
        let future = try day(2024, 1, 10)
        let item = try ObligationCalendar.status(
            obligation: obligation, coverage: [payment],
            actuals: CalendarActuals(available: [actual: Money("60", currency: .eur)], dates: [actual: future]),
            asOf: day(2024, 1, 5))
        #expect(item.paid.amount.isZero)
        #expect(item.remaining == obligation.terms.due)
        #expect(item.status == .unpaid)
        // Owner decision 1: coverage above a corrected record pays nothing and is named.
        let lowered = try ObligationCalendar.status(
            obligation: obligation, coverage: [payment],
            actuals: CalendarActuals(available: [actual: Money("50", currency: .eur)], dates: [actual: future]),
            asOf: day(2024, 1, 10))
        #expect(lowered.paid.amount.isZero)
        #expect(lowered.status == .unpaid)
        #expect(lowered.inactiveCoverage == [payment.id])
    }

    @Test func coverageOfARemovedRecordPaysNothingAndIsNamed() throws {
        let obligation = try obligation()
        let kept = component()
        let removed = component()
        let first = try coverage(of: obligation, on: kept, amount: "30")
        let second = try coverage(of: obligation, on: removed, amount: "40")
        let cutoff = try day(2024, 1, 5)
        let amounts = [kept: try Money("30", currency: .eur), removed: try Money("40", currency: .eur)]
        let dates = [kept: cutoff, removed: cutoff]
        let before = try ObligationCalendar.status(
            obligation: obligation, coverage: [first, second],
            actuals: CalendarActuals(available: amounts, dates: dates), asOf: cutoff)
        #expect(before.paid == (try Money("70", currency: .eur)))
        #expect(before.inactiveCoverage.isEmpty)
        let after = try ObligationCalendar.status(
            obligation: obligation, coverage: [first, second],
            actuals: CalendarActuals(available: amounts, dates: dates, removed: [removed]), asOf: cutoff)
        #expect(after.paid == (try Money("30", currency: .eur)))
        #expect(after.status == .partial)
        #expect(after.inactiveCoverage == [second.id])
        // Coverage of a record that does not exist is still an error.
        let keptAmount = try #require(amounts[kept])
        #expect(throws: DomainValidationError.missingReference("actual coverage basis")) {
            try ObligationCalendar.status(
                obligation: obligation, coverage: [first, second],
                actuals: CalendarActuals(available: [kept: keptAmount], dates: dates), asOf: cutoff)
        }
    }

    @Test func coverageOnTheCutoffDayCounts() throws {
        let obligation = try obligation()
        let actual = component()
        let payment = try coverage(of: obligation, on: actual, amount: "60")
        let cutoff = try day(2024, 1, 5)
        let item = try ObligationCalendar.status(
            obligation: obligation, coverage: [payment],
            actuals: CalendarActuals(available: [actual: Money("60", currency: .eur)], dates: [actual: cutoff]),
            asOf: cutoff)
        #expect(try item.paid == Money("60", currency: .eur))
        #expect(item.status == .partial)
    }

    @Test func effectiveCoverageNeedsItsActualDateAndTrashedCoverageDoesNot() throws {
        let obligation = try obligation()
        let actual = component()
        let payment = try coverage(of: obligation, on: actual, amount: "60")
        #expect(throws: DomainValidationError.missingReference("actual coverage date")) {
            try ObligationCalendar.status(
                obligation: obligation, coverage: [payment],
                actuals: CalendarActuals(available: [actual: Money("60", currency: .eur)], dates: [:]),
                asOf: day(2024, 1, 5))
        }
        let removed = try coverage(
            of: obligation, on: actual, amount: "60", state: .trashed(removedAt: Date(timeIntervalSince1970: 1)))
        let item = try ObligationCalendar.status(
            obligation: obligation, coverage: [removed],
            actuals: CalendarActuals(available: [actual: Money("60", currency: .eur)], dates: [:]),
            asOf: day(2024, 1, 5))
        #expect(item.paid.amount.isZero)
        #expect(item.status == .unpaid)
    }

    func status(
        paying amount: String?, settlement: ObligationSettlement = .init()
    ) throws -> ObligationCalendarItem {
        let obligation = try obligation()
        let actual = component()
        let payments = try amount.map { [try coverage(of: obligation, on: actual, amount: $0)] } ?? []
        return try ObligationCalendar.status(
            obligation: obligation, coverage: payments,
            actuals: CalendarActuals(
                available: [actual: Money("100", currency: .eur)], dates: [actual: day(2024, 1, 2)]),
            settlement: settlement, asOf: day(2024, 1, 5))
    }

    @Test func disputeMayCoverTheSettledPartOfTheClaim() throws {
        let partial = try status(paying: "60", settlement: ObligationSettlement(disputed: Money("50", currency: .eur)))
        #expect(try partial.remaining == Money("40", currency: .eur))
        #expect(try partial.disputed == Money("50", currency: .eur))
        #expect(partial.status == .partial)
        let paid = try status(paying: "100", settlement: ObligationSettlement(disputed: Money("30", currency: .eur)))
        #expect(paid.status == .paid)
        #expect(try paid.disputed == Money("30", currency: .eur))
    }

    @Test func disputeIsBoundedByTheStandingClaim() throws {
        let waived = try Money("20", currency: .eur)
        #expect(throws: DomainValidationError.outOfRange("disputed obligation")) {
            try status(
                paying: nil, settlement: ObligationSettlement(waived: waived, disputed: Money("81", currency: .eur)))
        }
        let edge = try status(
            paying: nil, settlement: ObligationSettlement(waived: waived, disputed: Money("80", currency: .eur)))
        #expect(try edge.disputed == Money("80", currency: .eur))
        #expect(throws: DomainValidationError.currencyMismatch) {
            try status(paying: nil, settlement: ObligationSettlement(disputed: Money("10", currency: .usd)))
        }
    }

    struct Entry {
        let direction: ObligationDirection
        let currency: Currency
        let due: String
        let disputed: String
    }

    func item(_ entry: Entry, date: FinancialDate) throws -> ObligationCalendarItem {
        let obligation = try Obligation(
            metadata: RecordMetadata(spaceID: spaceID),
            terms: ObligationTerms(
                direction: entry.direction, due: Money(entry.due, currency: entry.currency), dueDate: date))
        return try ObligationCalendar.status(
            obligation: obligation, coverage: [], actuals: .none,
            settlement: ObligationSettlement(disputed: Money(entry.disputed, currency: entry.currency)), asOf: date)
    }

    @Test func dayTotalsSplitDisputesByDirectionAndCurrency() throws {
        let date = try day(2024, 1, 1)
        let entries = [
            Entry(direction: .payable, currency: .eur, due: "60", disputed: "30"),
            Entry(direction: .receivable, currency: .eur, due: "20", disputed: "10"),
            Entry(direction: .payable, currency: .usd, due: "50", disputed: "5"),
        ]
        let items = try entries.map { try item($0, date: date) }
        let days = try ObligationCalendar.summarize(items: items, within: FinancialDateRange(start: date, end: date))
        let totals = try #require(days.first?.totals)
        let eur = try #require(totals.first { $0.currency == .eur })
        #expect(try eur.disputedPayable == Money("30", currency: .eur))
        #expect(try eur.disputedReceivable == Money("10", currency: .eur))
        let usd = try #require(totals.first { $0.currency == .usd })
        #expect(try usd.disputedPayable == Money("5", currency: .usd))
        #expect(usd.disputedReceivable.amount.isZero)
    }
}
