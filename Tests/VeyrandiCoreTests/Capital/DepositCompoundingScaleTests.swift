import Foundation
import Testing
import VeyrandiCore

struct DepositCompoundingScaleTests {
    /// 1000 USD at 5 percent a year, ACT/365, credited every day for three years (1095 capitalizations).
    /// Compounding every day gives about 1161.82. The `.timeLimit` trait is the only time guard: it is far above the
    /// cost of crediting interest in minor units and far below the cost of an unrounded exact balance.
    @Test(.timeLimit(.minutes(1))) func threeYearsOfDailyCapitalizationStayBounded() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let agreement = try DepositAgreement(
            metadata: metadata, accountUnit: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            principal: Money("1000", currency: .usd))
        let opened = try CapitalCalculationFixture.date()
        let maturity = try CapitalCalculationFixture.date(1, month: 1, year: 2029)
        let terms = try DepositTerms(
            metadata: metadata, agreement: ScopedReference(spaceID: metadata.spaceID, id: agreement.id),
            effective: FinancialDateRange(start: opened, end: maturity),
            policy: DepositPolicy(
                annualRate: ExactDecimal("0.05"), interest: .compound(capitalization: .daily(every: 1))))
        let input = try DepositCalculationInput(
            agreement: agreement, opened: opened, maturity: maturity, terms: [terms])
        let context = try CapitalCalculationFixture.context(metadata: metadata, cutoff: maturity)
        let result = try DepositEngine.evaluate(input, context: context, currentBasis: context.basis)
        let scenario = try #require(result.value)
        #expect(result.gaps.isEmpty)
        let terminal = scenario.terminal.value
        #expect(try terminal.compared(to: ExactRational(ExactDecimal("1161.50"))) == .orderedDescending)
        #expect(try terminal.compared(to: ExactRational(ExactDecimal("1162.20"))) == .orderedAscending)
        #expect(try scenario.grossInterest.value.compared(to: ExactRational(ExactDecimal("150"))) == .orderedDescending)
    }
}
