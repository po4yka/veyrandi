import Foundation
import VeyrandiCore

struct AnalyticsFixture {
    let day: FinancialDate
    let context: FinancialCalculationContext
    init() throws {
        day = try FinancialDate(year: 2026, month: 1, day: 1)
        let space = SpaceID()
        let basis = try CalculationReadBasis(
            spaceID: space, principal: .init(), storeID: UUID(),
            storeGeneration: .initial, accessRevision: AccessRevision(spaceID: space, generation: .initial))
        context = try FinancialCalculationContext(basis: basis, cutoff: day.adding(days: 90), reportingCurrency: .usd)
    }
    /// A context whose cutoff is later than the default one, for tests that use long horizons.
    func context(cutoffDay days: Int) throws -> FinancialCalculationContext {
        try FinancialCalculationContext(
            basis: context.basis, cutoff: day.adding(days: days), reportingCurrency: .usd)
    }
    func rational(_ value: String) throws -> ExactRational { try ExactRational(ExactDecimal(value)) }
    func money(_ value: String) throws -> Money { try Money(value, currency: .usd) }
    func range(_ first: Int, _ last: Int) throws -> FinancialDateRange {
        try FinancialDateRange(start: day.adding(days: first), end: day.adding(days: last))
    }
}
