import CostOfLifeCore
import Testing

struct CalculationScopeTests {
    @Test func missingInputsDoNotHideForeignDeclaredSumUnits() throws {
        let fixture = try CalculationFixture()
        let missing = EntityPointer(ScopedReference<LedgerEvent>(spaceID: fixture.space, id: EntityID()))
        let basis = try CalculationBasis(
            query: fixture.query(selection: [missing]), readBasis: fixture.readBasis, inputs: [])
        let step = try CalculationStepID("sum")
        let foreign = NumericUnit.asset(ScopedReference<Asset>(spaceID: SpaceID(), id: EntityID()))
        let operation = try CalculationOperation.sum(
            [.input(CalculationFieldKey(reference: missing, name: "amount"))], unit: foreign, policy: .strict)
        let program = try CalculationProgram(
            formula: "foreign sum",
            instructions: [CalculationInstruction(id: step, operation: operation)], output: .step(step))
        #expect(throws: DomainValidationError.scopeMismatch) {
            try CalculationEvaluator.execute(program: program, basis: basis, currentReadBasis: fixture.readBasis)
        }
    }

    @Test func missingDependencyMustValidateBothReferenceScopes() throws {
        let fixture = try CalculationFixture()
        let local = EntityPointer(ScopedReference<LedgerEvent>(spaceID: fixture.space, id: EntityID()))
        let foreign = EntityPointer(ScopedReference<LedgerEvent>(spaceID: SpaceID(), id: EntityID()))
        let basis = try CalculationBasis(query: fixture.query(selection: []), readBasis: fixture.readBasis, inputs: [])
        let program = try CalculationProgram(
            formula: "foreign gap", instructions: [],
            output: .literal(.missing([.missingDependency(owner: local, dependency: foreign)])))
        #expect(throws: DomainValidationError.scopeMismatch) {
            try CalculationEvaluator.execute(program: program, basis: basis, currentReadBasis: fixture.readBasis)
        }
    }

    @Test func callerCannotDisableTheExecutionResourceCeiling() throws {
        #expect(throws: DomainValidationError.outOfRange("calculation program")) {
            try CalculationProgram(
                formula: "unbounded", instructions: [],
                output: .literal(.quantity(ExactQuantity(value: .one, unit: .scalar))),
                limits: CalculationProgramLimits(steps: Int.max, operands: Int.max))
        }
    }
}
