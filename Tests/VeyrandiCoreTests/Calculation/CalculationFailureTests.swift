import Testing
import VeyrandiCore

struct CalculationFailureTests {
    @Test func unreachableStepsCannotContaminateOutput() throws {
        let fixture = try CalculationFixture()
        let basis = try CalculationBasis(query: fixture.query(selection: []), readBasis: fixture.readBasis, inputs: [])
        let step = try CalculationInstruction(
            id: CalculationStepID("unused"), operation: .sum([], unit: .scalar, policy: .strict))
        let program = try CalculationProgram(
            formula: "unused", instructions: [step],
            output: .literal(.quantity(ExactQuantity(value: .one, unit: .scalar))))
        #expect(throws: DomainValidationError.invalidValue("unreachable calculation step")) {
            try CalculationEvaluator.execute(program: program, basis: basis, currentReadBasis: fixture.readBasis)
        }
    }

    @Test func unknownFieldFailsButExplicitMissingCanBeOmitted() throws {
        let fixture = try CalculationFixture()
        let input = try fixture.input(amount: "20")
        let missing = EntityPointer(ScopedReference<LedgerEvent>(spaceID: fixture.space, id: EntityID()))
        let basis = try CalculationBasis(
            query: fixture.query(selection: [input.record.reference, missing]),
            readBasis: fixture.readBasis, inputs: [input])
        let wrong = try CalculationFieldKey(reference: input.record.reference, name: "typo")
        let invalid = try CalculationProgram(formula: "typo", instructions: [], output: .input(wrong))
        #expect(throws: DomainValidationError.missingReference("calculation field typo")) {
            try CalculationEvaluator.execute(program: invalid, basis: basis, currentReadBasis: fixture.readBasis)
        }
        let step = try CalculationStepID("sum")
        let values: [CalculationOperand] = [
            .input(try CalculationFieldKey(reference: input.record.reference, name: "amount")),
            .input(try CalculationFieldKey(reference: missing, name: "amount")),
        ]
        let program = try CalculationProgram(
            formula: "known total",
            instructions: [
                CalculationInstruction(id: step, operation: .sum(values, unit: .money(.eur), policy: .partial))
            ], output: .step(step))
        let result = try CalculationEvaluator.execute(
            program: program, basis: basis, currentReadBasis: fixture.readBasis)
        if case .partial(let missing) = result.result.coverage {
            #expect(missing.count == 1)
        } else {
            Issue.record("explicit omissions lost")
        }
        #expect(result.trace[0].omitted == [.missingRecord(missing)])
    }

    @Test func aMissingSiblingFieldDoesNotEraseKnownValuesInAnExplicitPartialSum() throws {
        let fixture = try CalculationFixture()
        let original = try fixture.input(amount: "20")
        let record = CalculationInputRevision(
            reference: original.record.reference, revision: original.record.revision,
            values: [
                .money(name: "amount", value: try Money("20", currency: .eur)),
                .missing(name: "unknown", reason: "absent"),
            ])
        let input = try ResolvedCalculationInput(
            record: record, metadata: original.metadata, readBasis: fixture.readBasis,
            details: CalculationInputDetails(dates: original.dates, disclosure: original.disclosure))
        let basis = try CalculationBasis(
            query: fixture.query(selection: [input.record.reference]), readBasis: fixture.readBasis, inputs: [input])
        let step = try CalculationStepID("sum")
        let operation = try CalculationOperation.sum(
            [
                .input(CalculationFieldKey(reference: input.record.reference, name: "amount")),
                .input(CalculationFieldKey(reference: input.record.reference, name: "unknown")),
            ], unit: .money(.eur), policy: .partial)
        let program = try CalculationProgram(
            formula: "partial fields",
            instructions: [CalculationInstruction(id: step, operation: operation)], output: .step(step))
        let evaluation = try CalculationEvaluator.execute(
            program: program, basis: basis, currentReadBasis: fixture.readBasis)
        #expect(
            evaluation.output
                == .quantity(ExactQuantity(value: ExactRational(ExactDecimal(integer: 20)), unit: .money(.eur))))
        if case .partial = evaluation.result.coverage {} else { Issue.record("known sibling value lost") }
    }

    private func execute(
        _ operation: CalculationOperation, fixture: CalculationFixture, inputs: [ResolvedCalculationInput],
        selection: [EntityPointer]
    ) throws -> CalculationEvaluation {
        let basis = try CalculationBasis(
            query: fixture.query(selection: selection), readBasis: fixture.readBasis, inputs: inputs)
        let step = try CalculationStepID("result")
        let program = try CalculationProgram(
            formula: "operand check", instructions: [CalculationInstruction(id: step, operation: operation)],
            output: .step(step))
        return try CalculationEvaluator.execute(program: program, basis: basis, currentReadBasis: fixture.readBasis)
    }

    @Test func invalidOperandsFailWhetherOrNotASiblingIsMissing() throws {
        let fixture = try CalculationFixture()
        let present = try fixture.input(amount: "20")
        let absent = EntityPointer(ScopedReference<LedgerEvent>(spaceID: fixture.space, id: EntityID()))
        let amount = try CalculationOperand.input(
            CalculationFieldKey(reference: present.record.reference, name: "amount"))
        let missing = try CalculationOperand.input(CalculationFieldKey(reference: absent, name: "amount"))
        let label = CalculationOperand.literal(.label("not a number"))
        let selection = [present.record.reference, absent]
        for other in [amount, missing] {
            #expect(throws: DomainValidationError.invalidValue("quantity operand")) {
                try execute(.add(label, other), fixture: fixture, inputs: [present], selection: selection)
            }
        }
        #expect(throws: DomainValidationError.currencyMismatch) {
            try execute(
                .sum([amount, missing], unit: .money(.usd), policy: .strict), fixture: fixture, inputs: [present],
                selection: selection)
        }
        let valid = try execute(
            .add(amount, missing), fixture: fixture, inputs: [present], selection: selection)
        if case .unavailable = valid.result.coverage {
        } else {
            Issue.record("valid addition with a gap was not unavailable")
        }
    }

    @Test func cyclesAndForeignAssetUnitsFail() throws {
        let fixture = try CalculationFixture()
        let basis = try CalculationBasis(query: fixture.query(selection: []), readBasis: fixture.readBasis, inputs: [])
        let first = try CalculationStepID("first")
        let second = try CalculationStepID("second")
        let one = CalculationOperand.literal(.quantity(ExactQuantity(value: .one, unit: .scalar)))
        let cyclic = try CalculationProgram(
            formula: "cycle",
            instructions: [
                CalculationInstruction(id: first, operation: .add(.step(second), one)),
                CalculationInstruction(id: second, operation: .add(.step(first), one)),
            ], output: .step(first))
        #expect(throws: DomainValidationError.invalidState("cyclic calculation")) {
            try CalculationEvaluator.execute(program: cyclic, basis: basis, currentReadBasis: fixture.readBasis)
        }
        let foreign = ExactQuantity(
            value: .one, unit: .asset(ScopedReference<Asset>(spaceID: SpaceID(), id: EntityID())))
        let program = try CalculationProgram(formula: "foreign", instructions: [], output: .literal(.quantity(foreign)))
        #expect(throws: DomainValidationError.scopeMismatch) {
            try CalculationEvaluator.execute(program: program, basis: basis, currentReadBasis: fixture.readBasis)
        }
    }
}
