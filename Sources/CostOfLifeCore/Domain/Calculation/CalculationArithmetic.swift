struct CalculationStepOutcome {
    let value: CalculationDatum
    let omissions: Set<CalculationGap>
    let quantization: QuantizedDecimal?
}

enum CalculationArithmetic {
    static func apply(_ operation: CalculationOperation, values: [CalculationDatum]) throws -> CalculationStepOutcome {
        let missing = values.reduce(into: Set<CalculationGap>()) { $0.formUnion($1.missing) }
        if case .sum(_, let unit, let policy) = operation {
            return try sum(values, unit: unit, policy: policy, missing: missing)
        }
        guard missing.isEmpty else {
            return CalculationStepOutcome(value: .missing(missing), omissions: [], quantization: nil)
        }
        if case .quantize(_, let policy) = operation {
            let quantity = try quantity(values[0])
            let rounded = try quantity.value.quantized(using: policy)
            return CalculationStepOutcome(
                value: .quantity(ExactQuantity(value: ExactRational(rounded.value), unit: quantity.unit)),
                omissions: [], quantization: rounded)
        }
        return CalculationStepOutcome(value: try binary(operation, values: values), omissions: [], quantization: nil)
    }

    static func quantity(_ value: CalculationDatum) throws -> ExactQuantity {
        guard case .quantity(let quantity) = value else { throw DomainValidationError.invalidValue("quantity operand") }
        return quantity
    }

    private static func binary(
        _ operation: CalculationOperation, values: [CalculationDatum]
    ) throws -> CalculationDatum {
        switch operation {
        case .applyRatio:
            guard case .ratio(let ratio) = values[0] else { throw DomainValidationError.invalidValue("ratio operand") }
            return .quantity(try ratio.applying(to: quantity(values[1])))
        case .convertMoney: return try convert(values)
        default: break
        }
        let first = try quantity(values[0])
        let second = try quantity(values[1])
        switch operation {
        case .add: return .quantity(try first.adding(second))
        case .subtract: return .quantity(try first.subtracting(second))
        case .ratio: return .ratio(try first.ratio(to: second))
        case .multiplyByScalar:
            try second.unit.requireMatching(.scalar)
            return .quantity(try first.scaled(by: second.value))
        case .divideByScalar:
            try second.unit.requireMatching(.scalar)
            return .quantity(ExactQuantity(value: try first.value.divided(by: second.value), unit: first.unit))
        default: throw DomainValidationError.invalidValue("binary calculation operation")
        }
    }

    private static func convert(_ values: [CalculationDatum]) throws -> CalculationDatum {
        let quantity = try quantity(values[0])
        guard case .rate(let rate) = values[1], case .money(let currency) = quantity.unit,
            currency == rate.pair.source
        else { throw DomainValidationError.currencyMismatch }
        return .quantity(
            ExactQuantity(
                value: try quantity.value.multiplied(by: ExactRational(rate.rate)),
                unit: .money(rate.pair.destination)))
    }

    private static func sum(
        _ values: [CalculationDatum], unit: NumericUnit, policy: CalculationSumPolicy,
        missing: Set<CalculationGap>
    ) throws -> CalculationStepOutcome {
        if policy == .strict, !missing.isEmpty {
            return CalculationStepOutcome(value: .missing(missing), omissions: [], quantization: nil)
        }
        var total = ExactQuantity(value: .zero, unit: unit)
        var included = 0
        for value in values {
            if case .missing = value { continue }
            total = try total.adding(quantity(value))
            included += 1
        }
        if included == 0, !missing.isEmpty {
            return CalculationStepOutcome(value: .missing(missing), omissions: [], quantization: nil)
        }
        return CalculationStepOutcome(value: .quantity(total), omissions: missing, quantization: nil)
    }
}
