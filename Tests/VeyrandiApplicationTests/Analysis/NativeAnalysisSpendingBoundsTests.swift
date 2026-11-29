import Foundation
import Testing
@testable import VeyrandiApplication
import VeyrandiCore

struct NativeAnalysisSpendingBoundsTests {
    @Test func theLongestPeriodStartsOneYearBeforeTheCutoffDay() throws {
        let cutoff = try FinancialDate(year: 2026, month: 9, day: 24)
        let earliest = try FinancialDate(year: 2025, month: 9, day: 24)
        #expect(try NativeSpendingRequest.earliestStart(cutoff: cutoff) == earliest)
    }

    @Test func aSelectedUnitThatTheBookDoesNotHoldIsAnInvalidScope() throws {
        let fixture = try SpendingFixture()
        let read = try fixture.read
        #expect(throws: NativeAnalysisFailure.invalidScope) {
            try NativeSpendingCalculation.facts(
                units: [EntityID<AccountUnit>()], spending: .init(), cutoff: fixture.entry.day, read: read)
        }
    }
}
