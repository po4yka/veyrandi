public enum StatisticalIncomeBasis: String, Hashable, Sendable { case gross, net, notApplicable }

public struct StatisticalMetricScope: Hashable, Sendable {
    public let definition: ComparisonDefinition
    public let period: FinancialDateRange
    public let vintage: String
    public init(definition: ComparisonDefinition, period: FinancialDateRange, vintage: String) throws {
        guard !vintage.isEmpty else { throw DomainValidationError.invalidValue("statistical vintage") }
        self.definition = definition
        self.period = period
        self.vintage = vintage
    }
}

public struct StatisticalMetricMeaning: Hashable, Sendable {
    public let incomeBasis: StatisticalIncomeBasis
    public let cohort: String
    public let components: Set<String>
    public let priceBasis: String
    public let normalization: String
    public init(
        incomeBasis: StatisticalIncomeBasis, cohort: String, components: Set<String>,
        priceBasis: String, normalization: String
    ) throws {
        guard !cohort.isEmpty, !components.isEmpty, components.allSatisfy({ !$0.isEmpty }),
            !priceBasis.isEmpty, !normalization.isEmpty
        else {
            throw DomainValidationError.invalidValue("statistical meaning")
        }
        self.incomeBasis = incomeBasis
        self.cohort = cohort
        self.components = components
        self.priceBasis = priceBasis
        self.normalization = normalization
    }
}

public struct StatisticalMetricContract: Hashable, Sendable {
    public let scope: StatisticalMetricScope
    public let meaning: StatisticalMetricMeaning
    public let unit: NumericUnit
    public init(scope: StatisticalMetricScope, meaning: StatisticalMetricMeaning, unit: NumericUnit) throws {
        if case .money(let currency) = unit {
            guard currency == scope.definition.reportingCurrency else { throw DomainValidationError.currencyMismatch }
        }
        switch scope.definition.metric {
        case .income, .consumption, .netWealth:
            guard case .money = unit else { throw DomainValidationError.invalidValue("monetary statistical metric") }
        case .workTime, .savingTime:
            guard case .duration = unit else { throw DomainValidationError.invalidValue("time statistical metric") }
        }
        self.scope = scope
        self.meaning = meaning
        self.unit = unit
    }
}

public struct StatisticalSelectedValue: Hashable, Sendable {
    public let contract: StatisticalMetricContract
    public let value: ExactQuantity
    public init(contract: StatisticalMetricContract, value: ExactQuantity) throws {
        guard value.unit == contract.unit else { throw DomainValidationError.invalidValue("statistical unit") }
        self.contract = contract
        self.value = value
    }
}

public struct StatisticalApprovedTransform: Hashable, Sendable {
    public let source: StatisticalMetricContract
    public let target: StatisticalMetricContract
    public let factor: ExactRational
    public let authorization: String
    public init(
        source: StatisticalMetricContract, target: StatisticalMetricContract,
        factor: ExactRational, authorization: String
    ) throws {
        guard factor.isPositive, !authorization.isEmpty else {
            throw DomainValidationError.invalidValue("statistical transform")
        }
        self.source = source
        self.target = target
        self.factor = factor
        self.authorization = authorization
    }
}
