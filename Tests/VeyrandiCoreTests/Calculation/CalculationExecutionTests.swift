import Testing

@testable import VeyrandiCore

struct CalculationExecutionTests {
    @Test func exactDivisionAndNamedRoundingHaveAnExecutionTrace() throws {
        let fixture = try CalculationFixture()
        let input = try fixture.input(amount: "10")
        let basis = try CalculationBasis(
            query: fixture.query(selection: [input.record.reference]),
            readBasis: fixture.readBasis, inputs: [input])
        let divided = try CalculationStepID("divide")
        let rounded = try CalculationStepID("round")
        let key = try CalculationFieldKey(reference: input.record.reference, name: "amount")
        let scalar = ExactQuantity(value: ExactRational(ExactDecimal(integer: 3)), unit: .scalar)
        let program = try CalculationProgram(
            formula: "third",
            instructions: [
                CalculationInstruction(
                    id: rounded, operation: .quantize(.step(divided), DecimalQuantization(scale: 2))),
                CalculationInstruction(
                    id: divided, operation: .divideByScalar(.input(key), .literal(.quantity(scalar)))),
            ], output: .step(rounded))
        let evaluation = try CalculationEvaluator.execute(
            program: program, basis: basis, currentReadBasis: fixture.readBasis)
        #expect(evaluation.trace.map(\.instruction.id) == [divided, rounded])
        let expected = try ExactDecimal("3.33")
        #expect(evaluation.trace[1].quantization?.value == expected)
        #expect(evaluation.trace[1].quantization?.basis.canonicalDenominator == "3")
        let snapshot = try evaluation.makeSnapshot(
            metadata: RecordMetadata(spaceID: fixture.space), currentReadBasis: fixture.readBasis)
        #expect(snapshot.basis == basis)
        #expect(snapshot.output == evaluation.output)
        #expect(throws: DomainValidationError.conflict) {
            try evaluation.makeSnapshot(
                metadata: RecordMetadata(spaceID: fixture.space),
                currentReadBasis: fixture.read(storeGeneration: Revision(1)))
        }
    }

    @Test func aLiteralCannotHideSelectedMissingData() throws {
        let fixture = try CalculationFixture()
        let missing = EntityPointer(ScopedReference<LedgerEvent>(spaceID: fixture.space, id: EntityID()))
        let basis = try CalculationBasis(
            query: fixture.query(selection: [missing]), readBasis: fixture.readBasis, inputs: [])
        let program = try CalculationProgram(
            formula: "constant", instructions: [],
            output: .literal(.quantity(ExactQuantity(value: .one, unit: .scalar))))
        let evaluation = try CalculationEvaluator.execute(
            program: program, basis: basis, currentReadBasis: fixture.readBasis)
        if case .unavailable = evaluation.result.coverage {
        } else {
            Issue.record("missing selection was marked complete")
        }
    }

    @Test func queryMembershipRejectsUnrelatedCapturedValues() throws {
        let fixture = try CalculationFixture()
        let selected = try fixture.input(amount: "10")
        let unrelated = try fixture.input(amount: "90")
        #expect(throws: DomainValidationError.invalidValue("unrelated calculation input")) {
            try CalculationBasis(
                query: fixture.query(selection: [selected.record.reference]),
                readBasis: fixture.readBasis, inputs: [selected, unrelated])
        }
    }

    @Test func forecastRequiresAnExplicitBound() throws {
        let fixture = try CalculationFixture()
        let query = try CalculationQuery(
            kind: .forecast, dates: CalculationDateScope(cutoff: fixture.day), reportingCurrency: .eur)
        #expect(throws: DomainValidationError.invalidValue("forecast horizon")) {
            try CalculationBasis(
                query: query, readBasis: fixture.readBasis, inputs: [], dateEligibility: .forecastHorizon)
        }
    }

    @Test func aDeclaredMissingFieldIsAGapNotALabel() throws {
        let fixture = try CalculationFixture()
        let original = try fixture.input(amount: "12")
        let record = CalculationInputRevision(
            reference: original.record.reference, revision: original.record.revision,
            values: [.missing(name: "amount", reason: "not supplied")])
        let input = try ResolvedCalculationInput(
            record: record, metadata: original.metadata, readBasis: fixture.readBasis,
            details: CalculationInputDetails(dates: original.dates, disclosure: original.disclosure))
        let basis = try CalculationBasis(
            query: fixture.query(selection: [input.record.reference]), readBasis: fixture.readBasis, inputs: [input])
        let key = try CalculationFieldKey(reference: input.record.reference, name: "amount")
        let step = try CalculationStepID("sum")
        let program = try CalculationProgram(
            formula: "missing field",
            instructions: [
                CalculationInstruction(id: step, operation: .sum([.input(key)], unit: .money(.eur), policy: .strict))
            ], output: .step(step))
        let evaluation = try CalculationEvaluator.execute(
            program: program, basis: basis, currentReadBasis: fixture.readBasis)
        #expect(evaluation.output == .missing([.missingField(key, reason: "not supplied")]))
        if case .unavailable = evaluation.result.coverage {} else { Issue.record("missing field was not unavailable") }
        for step in evaluation.trace {
            for operand in step.operands {
                if case .label = operand { Issue.record("a missing field became a label operand") }
            }
        }
        let missing: CalculationInputValue = .missing(name: "amount", reason: "not supplied")
        let datum: CalculationDatum? = missing.datum
        #expect(datum == nil)
    }
}
