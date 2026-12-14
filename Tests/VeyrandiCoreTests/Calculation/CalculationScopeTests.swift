import Foundation
import Testing
import VeyrandiCore

struct CalculationScopeTests {
    @Test func missingInputsDoNotHideForeignDeclaredSumUnits() throws {
        let fixture = try CalculationFixture()
        let missing = EntityPointer(ScopedReference<LedgerEvent>(spaceID: fixture.space, id: EntityID()))
        let basis = try CalculationBasis(
            query: fixture.query(selection: [missing]), readBasis: fixture.readBasis, inputs: [])
        let step = try CalculationStepID("sum")
        let foreign = NumericUnit.asset(ScopedReference<AssetUnit>(spaceID: SpaceID(), id: EntityID()))
        let operation = try CalculationOperation.sum(
            [.input(CalculationFieldKey(reference: missing, name: "amount"))], unit: foreign, policy: .strict)
        let program = try CalculationProgram(
            formula: "foreign sum",
            instructions: [CalculationInstruction(id: step, operation: operation)], output: .step(step))
        #expect(throws: DomainValidationError.scopeMismatch) {
            try CalculationEvaluator.execute(
                program: program, basis: basis, currentReadBasis: fixture.readBasis,
                calculatedAt: Date(timeIntervalSince1970: 0))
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
            try CalculationEvaluator.execute(
                program: program, basis: basis, currentReadBasis: fixture.readBasis,
                calculatedAt: Date(timeIntervalSince1970: 0))
        }
    }

    @Test func aMissingLiteralMustMatchTheBasisGaps() throws {
        let fixture = try CalculationFixture()
        let recorded = EntityPointer(ScopedReference<LedgerEvent>(spaceID: fixture.space, id: EntityID()))
        let unrecorded = EntityPointer(ScopedReference<LedgerEvent>(spaceID: fixture.space, id: EntityID()))
        let basis = try CalculationBasis(
            query: fixture.query(selection: [recorded]), readBasis: fixture.readBasis, inputs: [])
        func run(_ gap: CalculationGap) throws -> CalculationEvaluation {
            let program = try CalculationProgram(
                formula: "missing literal", instructions: [], output: .literal(.missing([gap])))
            return try CalculationEvaluator.execute(
                program: program, basis: basis, currentReadBasis: fixture.readBasis,
                calculatedAt: Date(timeIntervalSince1970: 0))
        }
        #expect(throws: DomainValidationError.invalidValue("calculation gap outside basis")) {
            try run(.missingRecord(unrecorded))
        }
        let repeated = try run(.missingRecord(recorded))
        if case .unavailable = repeated.result.coverage {} else { Issue.record("recorded gap was not unavailable") }
        let foreign = EntityPointer(ScopedReference<LedgerEvent>(spaceID: SpaceID(), id: EntityID()))
        #expect(throws: DomainValidationError.scopeMismatch) { try run(.missingRecord(foreign)) }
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
