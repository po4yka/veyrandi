import Foundation
import Testing
import VeyrandiCore

struct DepositCompoundingScaleTests {
    @Test(.timeLimit(.minutes(1))) func threeYearsOfDailyCapitalizationStayBounded() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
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
