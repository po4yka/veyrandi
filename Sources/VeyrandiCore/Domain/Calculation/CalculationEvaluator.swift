public import Foundation

public struct CalculationTraceStep: Hashable, Sendable {
    public let instruction: CalculationInstruction
    public let operands: [CalculationDatum]
    public let output: CalculationDatum
    public let omitted: Set<CalculationGap>
    public let quantization: QuantizedDecimal?
}

public enum CalculationEvaluator {
    public static func execute(
        program: CalculationProgram, basis: CalculationBasis,
        currentReadBasis: CalculationReadBasis, calculatedAt: Date = Date()
    ) throws -> CalculationEvaluation {
        try basis.requireCurrent(currentReadBasis)
        let definition = try CalculationDefinition(
            formula: program.formula, formulaVersion: program.version,
            query: basis.query, calculatedAt: calculatedAt,
            sourceVintages: Array(Set(basis.inputs.flatMap { $0.provenance.map(\.vintage) })).sorted())
        var resolver = CalculationResolver(basis: basis)
        var trace: [CalculationTraceStep] = []
        var omissions: Set<CalculationGap> = []
        for instruction in try CalculationGraph.ordered(program) {
            if case .sum(_, let unit, _) = instruction.operation {
                try unit.requireCalculationScope(basis.readBasis.spaceID)
            }
            let values = try instruction.operation.operands.map { try resolver.value($0) }
            let outcome = try CalculationArithmetic.apply(instruction.operation, values: values)
            try outcome.value.requireScope(basis.readBasis.spaceID)
            resolver.steps[instruction.id] = outcome.value
            omissions.formUnion(outcome.omissions)
            trace.append(
                CalculationTraceStep(
                    instruction: instruction, operands: values, output: outcome.value,
                    omitted: outcome.omissions, quantization: outcome.quantization))
        }
        var output = try resolver.value(program.output)
        let unaccounted = basis.gaps.subtracting(omissions)
        if !unaccounted.isEmpty { output = .missing(output.missing.union(unaccounted)) }
        let result = try CalculationProjection.result(
            output, omissions: omissions, currency: basis.query.reportingCurrency)
        return CalculationEvaluation(
            program: program, basis: basis, trace: trace, output: output,
            definition: definition, result: result)
    }
}

struct CalculationResolver {
    let basis: CalculationBasis
    var steps: [CalculationStepID: CalculationDatum] = [:]
    private let inputsByReference: [EntityPointer: ResolvedCalculationInput]
    private let gapsByReference: [EntityPointer: [CalculationGap]]

    init(basis: CalculationBasis) {
        self.basis = basis
        inputsByReference = Dictionary(uniqueKeysWithValues: basis.inputs.map { ($0.record.reference, $0) })
        gapsByReference = Dictionary(grouping: basis.gaps, by: \.reference)
    }

    func value(_ operand: CalculationOperand) throws -> CalculationDatum {
        switch operand {
        case .literal(let value):
            try value.requireScope(basis.readBasis.spaceID)
            guard value.missing.isSubset(of: basis.gaps) else {
                throw DomainValidationError.invalidValue("calculation gap outside basis")
            }
            return value
        case .step(let id):
            guard let value = steps[id] else { throw DomainValidationError.missingReference("calculation step") }
            return value
        case .input(let key): return try input(key)
        }
    }

    private func input(_ key: CalculationFieldKey) throws -> CalculationDatum {
        try key.reference.require(spaceID: basis.readBasis.spaceID)
        guard let input = inputsByReference[key.reference] else {
            guard basis.query.selection.contains(key.reference) else {
                throw DomainValidationError.missingReference("unselected calculation input")
            }
            return .missing([.missingRecord(key.reference)])
        }
        guard let field = input.record.values.first(where: { $0.fieldName == key.name }) else {
            throw DomainValidationError.missingReference("calculation field \(key.name)")
        }
        let gaps = Set(
            (gapsByReference[key.reference] ?? []).filter { gap in
                if case .missingField(let field, _) = gap { return field == key }
                return true
            })
        if !gaps.isEmpty { return .missing(gaps) }
        if case .missing(_, let reason) = field { return .missing([.missingField(key, reason: reason)]) }
        guard let datum = field.datum else { throw DomainValidationError.invalidState("calculation field value") }
        return datum
    }
}
