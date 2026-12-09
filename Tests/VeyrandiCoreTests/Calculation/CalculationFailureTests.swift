import Foundation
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
            try CalculationEvaluator.execute(
                program: program, basis: basis, currentReadBasis: fixture.readBasis,
                calculatedAt: Date(timeIntervalSince1970: 0))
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
            try CalculationEvaluator.execute(
                program: invalid, basis: basis, currentReadBasis: fixture.readBasis,
                calculatedAt: Date(timeIntervalSince1970: 0))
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
            program: program, basis: basis, currentReadBasis: fixture.readBasis,
            calculatedAt: Date(timeIntervalSince1970: 0))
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
            program: program, basis: basis, currentReadBasis: fixture.readBasis,
            calculatedAt: Date(timeIntervalSince1970: 0))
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
        return try CalculationEvaluator.execute(
            program: program, basis: basis, currentReadBasis: fixture.readBasis,
            calculatedAt: Date(timeIntervalSince1970: 0))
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

    private func missingRecordSum(
        count: Int, policy: CalculationSumPolicy, fixture: CalculationFixture
    ) throws -> (evaluation: CalculationEvaluation, ids: [String]) {
        let absent = (0..<count).map { _ in
            EntityPointer(ScopedReference<LedgerEvent>(spaceID: fixture.space, id: EntityID()))
        }
        let present = try fixture.input(amount: "5")
        let basis = try CalculationBasis(
            query: fixture.query(selection: absent + [present.record.reference]), readBasis: fixture.readBasis,
            inputs: [present])
        let operands = try (absent + [present.record.reference]).map {
            CalculationOperand.input(try CalculationFieldKey(reference: $0, name: "amount"))
        }
        let step = try CalculationStepID("sum")
        let program = try CalculationProgram(
            formula: "many gaps",
            instructions: [
                CalculationInstruction(id: step, operation: .sum(operands, unit: .money(.eur), policy: policy))
            ], output: .step(step))
        let evaluation = try CalculationEvaluator.execute(
            program: program, basis: basis, currentReadBasis: fixture.readBasis,
            calculatedAt: Date(timeIntervalSince1970: 0))
        return (evaluation, absent.map { $0.rawValue.uuidString }.sorted())
    }

    @Test func unavailableReasonIsBoundedButTheBasisKeepsEveryGap() throws {
        let fixture = try CalculationFixture()
        let (evaluation, ids) = try missingRecordSum(count: 25, policy: .strict, fixture: fixture)
        guard case .unavailable(let reason) = evaluation.result.coverage else {
            Issue.record("strict sum with gaps was not unavailable")
            return
        }
        let parts = reason.components(separatedBy: "; ")
        #expect(parts.count == 11)
        #expect(parts.last == "and 15 more gaps")
        for id in ids.prefix(10) { #expect(reason.contains(id)) }
        for id in ids.dropFirst(10) { #expect(!reason.contains(id)) }
        #expect(evaluation.basis.gaps.count == 25)
    }

    @Test func aShortPartialOmissionListHasNoCountEntry() throws {
        let fixture = try CalculationFixture()
        let (evaluation, ids) = try missingRecordSum(count: 3, policy: .partial, fixture: fixture)
        guard case .partial(let missing) = evaluation.result.coverage else {
            Issue.record("partial sum was not partial")
            return
        }
        #expect(missing.count == 3)
        for id in ids { #expect(missing.contains { $0.contains(id) }) }
        #expect(!missing.contains { $0.contains("more gaps") })
    }

    @Test func aDanglingStepReferenceHasOnePrecedenceOverUnreachableSteps() throws {
        let fixture = try CalculationFixture()
        let basis = try CalculationBasis(query: fixture.query(selection: []), readBasis: fixture.readBasis, inputs: [])
        let one = CalculationOperand.literal(.quantity(ExactQuantity(value: .one, unit: .scalar)))
        let reader = try CalculationInstruction(
            id: CalculationStepID("a"), operation: .add(.step(CalculationStepID("z")), one))
        let spare = try CalculationInstruction(id: CalculationStepID("b"), operation: .add(one, one))
        let third = try CalculationInstruction(id: CalculationStepID("c"), operation: .add(one, one))
        for instructions in [[reader, spare], [reader, spare, third]] {
            let program = try CalculationProgram(
                formula: "dangling", instructions: instructions, output: .step(CalculationStepID("a")))
            #expect(throws: DomainValidationError.missingReference("calculation step z")) {
                try CalculationEvaluator.execute(
                    program: program, basis: basis, currentReadBasis: fixture.readBasis,
                    calculatedAt: Date(timeIntervalSince1970: 0))
            }
        }
        let clean = try CalculationProgram(
            formula: "unreachable", instructions: [spare, third], output: .step(CalculationStepID("b")))
        #expect(throws: DomainValidationError.invalidValue("unreachable calculation step")) {
            try CalculationEvaluator.execute(
                program: clean, basis: basis, currentReadBasis: fixture.readBasis,
                calculatedAt: Date(timeIntervalSince1970: 0))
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
            try CalculationEvaluator.execute(
                program: cyclic, basis: basis, currentReadBasis: fixture.readBasis,
                calculatedAt: Date(timeIntervalSince1970: 0))
        }
        let foreign = ExactQuantity(
            value: .one, unit: .asset(ScopedReference<AssetUnit>(spaceID: SpaceID(), id: EntityID())))
        let program = try CalculationProgram(formula: "foreign", instructions: [], output: .literal(.quantity(foreign)))
        #expect(throws: DomainValidationError.scopeMismatch) {
            try CalculationEvaluator.execute(
                program: program, basis: basis, currentReadBasis: fixture.readBasis,
                calculatedAt: Date(timeIntervalSince1970: 0))
        }
    }
}
