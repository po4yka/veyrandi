public import Foundation

public enum CalculationKind: String, Hashable, Sendable {
    case balance, cashFlow, forecast, budget, funding, valuation, returnRate, workEquivalent, savingEquivalent,
        statisticalFact, scenario
}
public enum CalculationDateBasis: String, Hashable, Sendable { case financial, localEvent, booking, value }

public struct CalculationDateScope: Hashable, Sendable {
    public let cutoff: FinancialDate
    public let period: FinancialDateRange?
    public let dateBasis: CalculationDateBasis

    public init(
        cutoff: FinancialDate, period: FinancialDateRange? = nil, dateBasis: CalculationDateBasis = .financial
    ) {
        self.cutoff = cutoff
        self.period = period
        self.dateBasis = dateBasis
    }
}

public struct CalculationQuery: Hashable, Sendable {
    public let kind: CalculationKind
    public let dates: CalculationDateScope
    public let reportingCurrency: Currency
    public let selection: [EntityPointer]

    public init(
        kind: CalculationKind, dates: CalculationDateScope, reportingCurrency: Currency, selection: [EntityPointer] = []
    ) throws {
        try PlanningValidation.unique(selection)
        self.kind = kind
        self.dates = dates
        self.reportingCurrency = reportingCurrency
        self.selection = selection.sorted {
            ($0.spaceID.rawValue.uuidString, $0.calculationOrder) < (
                $1.spaceID.rawValue.uuidString, $1.calculationOrder
            )
        }
    }
}

public struct CalculationDefinition: Hashable, Sendable {
    public let formula: String
    public let formulaVersion: Revision
    public let query: CalculationQuery
    public let calculatedAt: Date
    public let sourceVintages: [String]

    public init(
        formula: String, formulaVersion: Revision, query: CalculationQuery, calculatedAt: Date,
        sourceVintages: [String] = []
    ) throws {
        try PlanningValidation.name(formula)
        guard calculatedAt.timeIntervalSinceReferenceDate.isFinite else {
            throw DomainValidationError.invalidValue("calculation time")
        }
        self.formula = formula
        self.formulaVersion = formulaVersion
        self.query = query
        self.calculatedAt = calculatedAt
        for vintage in sourceVintages { try PlanningValidation.name(vintage) }
        self.sourceVintages = Array(Set(sourceVintages)).sorted()
    }
}

public enum CalculationInputValue: Hashable, Sendable {
    case money(name: String, value: Money)
    case quantity(name: String, value: ExactDecimal)
    case exact(name: String, value: ExactQuantity)
    case ratio(name: String, value: ExactRatio)
    case missing(name: String, reason: String)
    case rate(name: String, value: ExchangeRateBasis)
    case price(name: String, value: PriceBasis)
    case date(name: String, value: FinancialDate)
    case label(name: String, value: String)
}

public struct CalculationInputRevision: Hashable, Sendable {
    public let reference: EntityPointer
    public let revision: Revision
    public let values: [CalculationInputValue]

    public init(reference: EntityPointer, revision: Revision, values: [CalculationInputValue]) {
        self.reference = reference
        self.revision = revision
        self.values = values
    }
}

public enum CalculationCoverage: Hashable, Sendable {
    case complete, partial(missing: [String]), unavailable(reason: String)
}
public enum CalculationValue: Hashable, Sendable {
    case money(Money)
    case exactQuantity(ExactQuantity)
    case exactRatio(ExactRatio)
    case quantity(ExactDecimal)
    case ratio(ExactDecimal)
    case date(FinancialDate)
    case unavailable(reason: String)
}

public struct CalculationResult: Hashable, Sendable {
    public let value: CalculationValue
    public let coverage: CalculationCoverage

    public init(value: CalculationValue, coverage: CalculationCoverage) throws {
        if case .partial(let missing) = coverage {
            guard !missing.isEmpty else { throw DomainValidationError.invalidValue("empty partial coverage") }
        }
        if case .unavailable(let reason) = value {
            try PlanningValidation.name(reason)
            guard case .unavailable(let coverageReason) = coverage else {
                throw DomainValidationError.invalidValue("unavailable calculation coverage")
            }
            try PlanningValidation.name(coverageReason)
            guard coverageReason == reason else {
                throw DomainValidationError.invalidValue("unavailable calculation coverage")
            }
        } else if case .unavailable = coverage {
            throw DomainValidationError.invalidValue("unavailable calculation value")
        }
        self.value = value
        self.coverage = coverage
    }
}

public struct CalculationSnapshot: DomainEntity, Hashable, Sendable {
    public static let stableTag = "CalculationSnapshot"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let definition: CalculationDefinition
    public let inputs: [CalculationInputRevision]
    public let result: CalculationResult

    public let basis: CalculationBasis
    public let program: CalculationProgram
    public let trace: [CalculationTraceStep]
    public let output: CalculationDatum

    init(id: EntityID<Self>, metadata: RecordMetadata, evaluation: CalculationEvaluation) {
        self.id = id
        self.metadata = metadata
        definition = evaluation.definition
        inputs = evaluation.basis.inputs.map(\.record)
        result = evaluation.result
        basis = evaluation.basis
        program = evaluation.program
        trace = evaluation.trace
        output = evaluation.output
    }
}
