import Foundation
import Testing
import VeyrandiCore

struct CalculationCompositionTests {
    @Test func recurringMoneyIsConvertedBeforeOneFinalRounding() throws {
        let space = SpaceID()
        let metadata = try RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 0))
        let day = try FinancialDate(year: 2026, month: 10, day: 4)
        let reference = EntityPointer(ScopedReference<LedgerEvent>(spaceID: space, id: .init()))
        let read = try CalculationReadBasis(
            spaceID: space, principal: .init(), storeID: UUID(),
            storeGeneration: .initial, accessRevision: AccessRevision(spaceID: space, generation: .initial))
        let rate = try ExchangeRateBasis(
            pair: CurrencyPair(source: .eur, destination: .usd),
            rate: ExactDecimal("3"), provenance: RateProvenance(source: "User", date: day))
        let input = try ResolvedCalculationInput(
            record: .init(
                reference: reference, revision: .initial,
                values: [.money(name: "amount", value: Money("1", currency: .eur)), .rate(name: "FX", value: rate)]),
            metadata: metadata, readBasis: read,
            details: .init(
                dates: DateRoles(financialDate: day, recordedAt: Date(timeIntervalSince1970: 0)),
                disclosure: CalculationDisclosure(domains: [.activity])))
        let query = try CalculationQuery(
            kind: .cashFlow, dates: .init(cutoff: day), reportingCurrency: .usd,
            selection: [reference])
        let basis = try CalculationBasis(query: query, readBasis: read, inputs: [input])
        let divide = try CalculationStepID("divide")
        let convert = try CalculationStepID("convert")
        let round = try CalculationStepID("round")
        let third = CalculationOperand.literal(
            .quantity(.init(value: ExactRational(try ExactDecimal("3")), unit: .scalar)))
        let policy = try DecimalQuantization(scale: 2)
        let program = try CalculationProgram(
            formula: "quotient-conversion",
            instructions: [
                .init(id: round, operation: .quantize(.step(convert), policy)),
                .init(
                    id: divide,
                    operation: .divideByScalar(.input(CalculationFieldKey(reference: reference, name: "amount")), third)
                ),
                .init(
                    id: convert,
                    operation: .convertMoney(
                        .step(divide), rate: .input(CalculationFieldKey(reference: reference, name: "FX")))),
            ], output: .step(round))
        let calculation = try CalculationEvaluator.execute(
            program: program, basis: basis, currentReadBasis: read, calculatedAt: Date(timeIntervalSince1970: 0))
        #expect(calculation.output == .quantity(.init(value: .one, unit: .money(.usd))))
        #expect(calculation.trace.map(\.instruction.id) == [divide, convert, round])
        #expect(
            calculation.trace.first?.output
                == .quantity(
                    .init(
                        value: try ExactRational(numerator: .one, denominator: ExactDecimal("3")), unit: .money(.eur))))
        #expect(calculation.trace.last?.quantization?.basis == .one)
        #expect(calculation.trace.last?.quantization?.policy == policy)
        #expect(calculation.trace.last?.quantization?.wasRounded == false)
        #expect(calculation.trace[1].operands[1] == .rate(rate))
        let snapshot = try calculation.makeSnapshot(metadata: metadata, currentReadBasis: read)
        #expect(snapshot.inputs == [input.record])
        #expect(snapshot.result.coverage == .complete)
    }
    @Test func sameBasisProducesEUR20RegardlessOfCaptureAndProgramOrder() throws {
        let fixture = try ReadIntegrityFixture()
        let first = try fixture.input()
        let secondReference = EntityPointer(
            ScopedReference<LedgerEvent>(spaceID: fixture.metadata.spaceID, id: .init()))
        let second = try ResolvedCalculationInput(
            record: .init(
                reference: secondReference, revision: .initial,
                values: [.money(name: "amount", value: Money("8", currency: .eur))]), metadata: fixture.metadata,
            readBasis: fixture.read,
            details: .init(
                dates: DateRoles(financialDate: fixture.day, recordedAt: Date(timeIntervalSince1970: 0)),
                disclosure: first.disclosure))
        let sum = try CalculationStepID("sum")
        let round = try CalculationStepID("round")
        let addition = try CalculationInstruction(
            id: sum,
            operation: .add(
                .input(CalculationFieldKey(reference: first.record.reference, name: "amount")),
                .input(CalculationFieldKey(reference: secondReference, name: "amount"))))
        let quantization = try CalculationInstruction(
            id: round, operation: .quantize(.step(sum), DecimalQuantization(scale: 2)))
        let instant = Date(timeIntervalSince1970: 100)
        var executions: [CalculationEvaluation] = []
        for inputs in [[first, second], [second, first]] {
            let query = try CalculationQuery(
                kind: .cashFlow, dates: .init(cutoff: fixture.day), reportingCurrency: .eur,
                selection: inputs.map(\.record.reference))
            let basis = try CalculationBasis(query: query, readBasis: fixture.read, inputs: inputs)
            for instructions in [[addition, quantization], [quantization, addition]] {
                let program = try CalculationProgram(
                    formula: "sum-captured", instructions: instructions, output: .step(round))
                executions.append(
                    try CalculationEvaluator.execute(
                        program: program, basis: basis,
                        currentReadBasis: fixture.read, calculatedAt: instant))
            }
        }
        #expect(executions.count == 4)
        #expect(executions.allSatisfy { $0 == executions[0] })
        let output = MoneyCalculations.quantity(try Money("20", currency: .eur))
        #expect(executions[0].output == .quantity(output))
        #expect(executions[0].trace.map(\.instruction.id) == [sum, round])
        let snapshot = try executions[0].makeSnapshot(metadata: fixture.metadata, currentReadBasis: fixture.read)
        #expect(snapshot.output == .quantity(output))
        #expect(snapshot.inputs.count == 2)
    }

}
