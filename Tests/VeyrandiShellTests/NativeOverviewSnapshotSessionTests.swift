import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiUI

@Suite("Overview result holder")
@MainActor
struct NativeOverviewSnapshotSessionTests {
    @Test("The root publishes a result and clears it")
    func publishAndClear() throws {
        let session = NativeOverviewSnapshotSession()
        #expect(session.snapshot == nil)
        let snapshot = try OverviewRouteFixture.emptySnapshot()
        session.publish(snapshot)
        #expect(session.snapshot == snapshot)
        session.publish(nil)
        #expect(session.snapshot == nil)
        let day = try FinancialDate(year: 2026, month: 10, day: 17)
        session.selectedDay = day
        #expect(session.selectedDay == day)
        session.selectedDay = nil
        #expect(session.selectedDay == nil)
    }

    @Test("A day or category that the result does not hold resolves to no subject")
    func missingSubjects() throws {
        let snapshot = try OverviewRouteFixture.emptySnapshot()
        let outside = try FinancialDate(year: 2025, month: 1, day: 1)
        #expect(OverviewRouteResolution.day(outside, in: snapshot) == nil)
        let selector = OverviewRoute.CategorySelector(categoryID: UUID(), isOther: false, scope: .month)
        #expect(OverviewRouteResolution.category(selector, in: snapshot) == nil)
        #expect(OverviewRouteResolution.flow(.income, in: snapshot).isEmpty)
        #expect(OverviewRouteResolution.period(in: snapshot).isEmpty)
    }

    @Test("A day inside the month resolves to its records")
    func dayInsideTheMonth() throws {
        let snapshot = try OverviewRouteFixture.emptySnapshot()
        let today = try FinancialDate(year: 2026, month: 10, day: 17)
        #expect(OverviewRouteResolution.day(today, in: snapshot) == [])
    }
}

enum OverviewRouteFixture {
    /// A calculated Overview result of an empty ledger for October 2026.
    static func emptySnapshot() throws -> NativeOverviewSnapshot {
        let space = SpaceID()
        let basis = try CalculationReadBasis(
            spaceID: space, principal: EntityID<LocalIdentity>(), storeID: UUID(), storeGeneration: .initial,
            accessRevision: .init(spaceID: space, generation: .initial))
        let read = try FinancialEngineRead(ledger: .init(spaceID: space), basis: basis)
        let period = try FinancialDateRange(
            start: FinancialDate(year: 2026, month: 10, day: 1), end: FinancialDate(year: 2026, month: 10, day: 31))
        let query = try NativeOverviewQuery(
            period: period, today: FinancialDate(year: 2026, month: 10, day: 17), firstWeekday: 2,
            reportingCurrency: .eur, rates: [], valuationInstant: Date(timeIntervalSinceReferenceDate: 0),
            timeZone: .gmt)
        return try NativeOverviewProjection.calculate(read: read, query: query)
    }
}
