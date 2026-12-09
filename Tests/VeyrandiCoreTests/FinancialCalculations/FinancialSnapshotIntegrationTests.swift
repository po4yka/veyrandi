import Foundation
import Testing
import VeyrandiCore

@Suite struct FinancialSnapshotIntegrationTests {
    @Test func kernelExactResultFlowsThroughExecutedSnapshot() throws {
        let base = try FinancialEngineFixture()
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let rule = try ManualTaxRule(
            metadata: base.metadata, name: "Synthetic user rate",
            effective: .init(start: base.day, end: base.day), method: .rate(ExactDecimal("0.1")))
        let amount = try ExactRational(ExactDecimal("100")).divided(by: ExactRational(ExactDecimal("3")))
        let result = try LifeCalculationEngine.tax(
            .init(
                context: context, rule: rule, date: base.day,
                base: .init(value: amount, unit: .money(.usd))), currentReadBasis: base.basis
        ).calculation
        let reference = EntityPointer(ScopedReference<ManualTaxRule>(spaceID: base.metadata.spaceID, id: rule.id))
        let record = CalculationInputRevision(
            reference: reference, revision: rule.metadata.revision,
            values: [try result.inputValue(name: "calculatedTax", currentReadBasis: base.basis)])
        let resolved = try ResolvedCalculationInput(
            record: record, metadata: rule.metadata, readBasis: base.basis,
            details: .init(
                dates: .init(financialDate: base.day, recordedAt: Date(timeIntervalSince1970: 0)),
                disclosure: .init(domains: [.activity])))
        let query = try CalculationQuery(
            kind: .scenario, dates: .init(cutoff: base.day), reportingCurrency: .usd,
            selection: [reference])
        let basis = try CalculationBasis(query: query, readBasis: base.basis, inputs: [resolved])
        let program = try CalculationProgram(
            formula: result.formula, version: result.version, instructions: [],
            output: .input(.init(reference: reference, name: "calculatedTax")))
        let evaluation = try CalculationEvaluator.execute(
            program: program, basis: basis, currentReadBasis: base.basis, calculatedAt: Date(timeIntervalSince1970: 0))
        let snapshot = try evaluation.makeSnapshot(metadata: base.metadata, currentReadBasis: base.basis)
        #expect(snapshot.output == .quantity(try #require(result.value)))
        #expect(snapshot.inputs == [record])
        #expect(snapshot.result.coverage == .complete)
    }
    @Test func partialKernelCannotClaimAnExactSnapshotField() throws {
        let base = try FinancialEngineFixture()
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let result = try FinancialCalculationResult(
            context: context, formula: "Partial subtotal",
            value: ExactQuantity(value: .one, unit: .money(.usd)), gaps: ["Unknown cost"])
        #expect(
            try result.inputValue(name: "amount", currentReadBasis: base.basis)
                == .missing(name: "amount", reason: "Unknown cost"))
    }
}
