import Testing
import VeyrandiCore

@Suite struct CommonFinancialBoundaryTests {
    @Test func rateFreshnessAndConflictingObservationsAreExplicit() throws {
        let base = try FinancialEngineFixture()
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.8"),
            provenance: .init(source: "Synthetic rate", date: base.day))
        let cutoff = try base.day.adding(days: 10)
        let context = try FinancialCalculationContext(
            basis: base.basis, cutoff: cutoff, reportingCurrency: .eur, rates: [rate]
        )
        .applying(exchangePolicy: ExchangeSelectionPolicy(maximumAgeDays: 3))
        #expect(try context.converted(Money("10", currency: .usd)) == nil)
        #expect(try context.capturing([]).exchangePolicy == context.exchangePolicy)
        let conflicting = try ExchangeRateBasis(pair: rate.pair, rate: ExactDecimal("0.9"), provenance: rate.provenance)
        #expect(throws: DomainValidationError.conflict) {
            try ExchangeSelection.select(pair: rate.pair, asOf: cutoff, rates: [rate, conflicting])
        }
    }
    @Test func accessChangeAndConflictingCapturedRevisionFail() throws {
        let base = try FinancialEngineFixture()
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let access = try AccessRevision(
            spaceID: base.basis.spaceID, generation: base.basis.accessRevision.generation.advanced())
        let changed = try CalculationReadBasis(
            spaceID: base.basis.spaceID, principal: base.basis.principal,
            storeID: base.basis.storeID, storeGeneration: base.basis.storeGeneration, accessRevision: access)
        #expect(throws: DomainValidationError.conflict) { try context.requireCurrent(changed) }
        let ref = ScopedReference(spaceID: base.metadata.spaceID, id: base.account.id)
        let record = try FinancialInputCapture.record(ref, metadata: base.metadata)
        let captured = try context.capturing([record])
        #expect(throws: DomainValidationError.conflict) {
            try captured.capturing([
                .init(reference: record.reference, revision: record.revision.advanced(), values: [])
            ])
        }
    }
    @Test func mismatchedLedgerGenerationCannotBeRead() throws {
        let base = try FinancialEngineFixture()
        let changed = try CalculationReadBasis(
            spaceID: base.basis.spaceID, principal: base.basis.principal,
            storeID: base.basis.storeID, storeGeneration: base.basis.storeGeneration.advanced(),
            accessRevision: base.basis.accessRevision)
        let context = try FinancialCalculationContext(basis: changed, cutoff: base.day, reportingCurrency: .usd)
        #expect(throws: DomainValidationError.conflict) { try FinancialLedgerRead(context: context, ledger: base.book) }
    }
}

extension CommonFinancialBoundaryTests {
    @Test func sameRevisionFieldsMergeWithoutDiscardingCapturedValues() throws {
        let base = try FinancialEngineFixture()
        let ref = ScopedReference(spaceID: base.metadata.spaceID, id: base.account.id)
        let first = try FinancialInputCapture.record(
            ref, metadata: base.metadata, values: [.label(name: "name", value: base.account.name)])
        let second = try FinancialInputCapture.record(
            ref, metadata: base.metadata, values: [.label(name: "type", value: base.account.type.rawValue)])
        let context = try FinancialCalculationContext(
            basis: base.basis, cutoff: base.day, reportingCurrency: .usd, inputs: [first])
        let captured = try context.capturing([second])
        #expect(captured.inputs.first?.values.count == 2)
        let bad = try FinancialInputCapture.record(
            ref, metadata: base.metadata, values: [.label(name: "name", value: "Different")])
        #expect(throws: DomainValidationError.conflict) { try captured.capturing([bad]) }
    }
}
