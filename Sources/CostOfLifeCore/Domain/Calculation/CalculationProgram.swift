public struct CalculationStepID: Hashable, Sendable, Comparable {
    public let rawValue: String
    public init(_ rawValue: String) throws {
        try PlanningValidation.name(rawValue)
        self.rawValue = rawValue
    }
    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}

public enum CalculationOperand: Hashable, Sendable {
    case input(CalculationFieldKey), step(CalculationStepID), literal(CalculationDatum)
}

public enum CalculationSumPolicy: Hashable, Sendable { case strict, partial }

public enum CalculationOperation: Hashable, Sendable {
    case add(CalculationOperand, CalculationOperand)
    case subtract(CalculationOperand, CalculationOperand)
    case multiplyByScalar(CalculationOperand, CalculationOperand)
    case divideByScalar(CalculationOperand, CalculationOperand)
    case ratio(CalculationOperand, CalculationOperand)
    case applyRatio(CalculationOperand, CalculationOperand)
    case convertMoney(CalculationOperand, rate: CalculationOperand)
    case quantize(CalculationOperand, DecimalQuantization)
    case sum([CalculationOperand], unit: NumericUnit, policy: CalculationSumPolicy)

    var operands: [CalculationOperand] {
        switch self {
        case .add(let first, let second), .subtract(let first, let second), .multiplyByScalar(let first, let second),
            .divideByScalar(let first, let second), .ratio(let first, let second), .applyRatio(let first, let second),
            .convertMoney(let first, let second):
            return [first, second]
        case .quantize(let first, _): return [first]
        case .sum(let values, _, _): return values
        }
    }
}

public struct CalculationInstruction: Hashable, Sendable {
    public let id: CalculationStepID
    public let operation: CalculationOperation
    public init(id: CalculationStepID, operation: CalculationOperation) {
        self.id = id
        self.operation = operation
    }
}

public struct CalculationProgramLimits: Hashable, Sendable {
    public let steps: Int
    public let operands: Int
    public static let `default` = Self(steps: 1024, operands: 16384)
    public init(steps: Int, operands: Int) {
        self.steps = steps
        self.operands = operands
    }
}

public struct CalculationProgram: Hashable, Sendable {
    public let formula: String
    public let version: Revision
    public let instructions: [CalculationInstruction]
    public let output: CalculationOperand
    public let limits: CalculationProgramLimits
    public init(
        formula: String, version: Revision = .initial, instructions: [CalculationInstruction],
        output: CalculationOperand, limits: CalculationProgramLimits = .default
    ) throws {
        try PlanningValidation.name(formula)
        guard limits.steps > 0, limits.steps <= 1024, limits.operands > 0, limits.operands <= 16384,
            instructions.count <= limits.steps,
            instructions.reduce(1, { $0 + $1.operation.operands.count }) <= limits.operands
        else {
            throw DomainValidationError.outOfRange("calculation program")
        }
        try PlanningValidation.unique(instructions.map(\.id))
        self.formula = formula
        self.version = version
        self.instructions = instructions.sorted { $0.id < $1.id }
        self.output = output
        self.limits = limits
    }
}
