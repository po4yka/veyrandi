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
            metadata: RecordMetadata(spaceID: spaceID, createdAt: Date(timeIntervalSince1970: 0), state: state),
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
            obligation: obligation, coverage: [payment], availableActual: [actual: Money("60", currency: .eur)],
            actualDates: [actual: future], asOf: day(2024, 1, 5))
        #expect(item.paid.amount.isZero)
        #expect(item.remaining == obligation.terms.due)
        #expect(item.status == .unpaid)
        #expect(throws: DomainValidationError.outOfRange("actual coverage")) {
            try ObligationCalendar.status(
                obligation: obligation, coverage: [payment], availableActual: [actual: Money("50", currency: .eur)],
                actualDates: [actual: future], asOf: day(2024, 1, 5))
        }
    }

    @Test func coverageOnTheCutoffDayCounts() throws {
        let obligation = try obligation()
        let actual = component()
        let payment = try coverage(of: obligation, on: actual, amount: "60")
        let cutoff = try day(2024, 1, 5)
        let item = try ObligationCalendar.status(
            obligation: obligation, coverage: [payment], availableActual: [actual: Money("60", currency: .eur)],
            actualDates: [actual: cutoff], asOf: cutoff)
        #expect(try item.paid == Money("60", currency: .eur))
        #expect(item.status == .partial)
    }

    @Test func effectiveCoverageNeedsItsActualDateAndTrashedCoverageDoesNot() throws {
        let obligation = try obligation()
        let actual = component()
        let payment = try coverage(of: obligation, on: actual, amount: "60")
        #expect(throws: DomainValidationError.missingReference("actual coverage date")) {
            try ObligationCalendar.status(
                obligation: obligation, coverage: [payment], availableActual: [actual: Money("60", currency: .eur)],
                actualDates: [:], asOf: day(2024, 1, 5))
        }
        let removed = try coverage(
            of: obligation, on: actual, amount: "60", state: .trashed(removedAt: Date(timeIntervalSince1970: 1)))
        let item = try ObligationCalendar.status(
            obligation: obligation, coverage: [removed], availableActual: [actual: Money("60", currency: .eur)],
            actualDates: [:], asOf: day(2024, 1, 5))
        #expect(item.paid.amount.isZero)
        #expect(item.status == .unpaid)
    }
}
