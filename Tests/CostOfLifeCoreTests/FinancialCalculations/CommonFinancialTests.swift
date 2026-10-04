import CostOfLifeCore
import Testing

@Suite struct CommonFinancialTests {
    @Test func contextRejectsChangedGenerationAndAccess() throws {
        let fixture = try FinancialEngineFixture()
        let context = try FinancialCalculationContext(
            basis: fixture.basis, cutoff: fixture.day, reportingCurrency: .usd)
        let changed = try CalculationReadBasis(
            spaceID: fixture.basis.spaceID, principal: fixture.basis.principal, storeID: fixture.basis.storeID,
            storeGeneration: fixture.basis.storeGeneration.advanced(), accessRevision: fixture.basis.accessRevision)
        #expect(throws: DomainValidationError.conflict) { try context.requireCurrent(changed) }
    }
    @Test func inverseRatePreservesExactAmount() throws {
        let fixture = try FinancialEngineFixture()
        let rate = try ExchangeRateBasis(
            pair: CurrencyPair(source: .usd, destination: .eur), rate: ExactDecimal("0.8"),
            provenance: RateProvenance(source: "Synthetic", date: fixture.day))
        let context = try FinancialCalculationContext(
            basis: fixture.basis, cutoff: fixture.day, reportingCurrency: .usd, rates: [rate])
        #expect(try context.converted(Money("10", currency: .eur))?.value == ExactRational(ExactDecimal("12.5")))
    }

    @Test func contextCapturesResolvedInputRevisions() throws {
        let base = try FinancialEngineFixture()
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let record = CalculationInputRevision(
            reference: EntityPointer(ScopedReference<Account>(spaceID: base.metadata.spaceID, id: base.account.id)),
            revision: base.metadata.revision, values: [])
        let captured = try context.capturing([record])
        #expect(captured.inputs == [record])
    }

}
