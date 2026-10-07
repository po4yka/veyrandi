public enum StatisticalIncomeBasis: String, Hashable, Sendable { case gross, net, notApplicable }

public struct StatisticalMetricScope: Hashable, Sendable {
    public let definition: ComparisonDefinition
    public let period: FinancialDateRange
    public let vintage: String
    public init(definition: ComparisonDefinition, period: FinancialDateRange, vintage: String) throws {
        guard let vintage = DomainText.label(vintage, maximumLength: 256) else {
            throw DomainValidationError.invalidValue("statistical vintage")
        }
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
        let labels = components.map { DomainText.label($0, maximumLength: 256) }
        guard let cohort = DomainText.label(cohort, maximumLength: 256), !labels.isEmpty,
            labels.allSatisfy({ $0 != nil }),
            let priceBasis = DomainText.label(priceBasis, maximumLength: 256),
            let normalization = DomainText.label(normalization, maximumLength: 256)
        else {
            throw DomainValidationError.invalidValue("statistical meaning")
        }
        self.incomeBasis = incomeBasis
        self.cohort = cohort
        self.components = Set(labels.compactMap { $0 })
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
        let basisMatches =
            scope.definition.metric == .income
            ? meaning.incomeBasis != .notApplicable : meaning.incomeBasis == .notApplicable
        guard basisMatches else { throw DomainValidationError.invalidValue("statistical income basis") }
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

    /// The first differing field in the order of the comparison contract, or nil when the contracts are equal.
    func firstDifference(from other: StatisticalMetricContract) -> String? {
        let mine = scope.definition
        let theirs = other.scope.definition
        let fields: [(String, Bool)] = [
            ("metric", mine.metric == theirs.metric),
            ("geography", mine.geography == theirs.geography),
            ("population", mine.population == theirs.population),
            ("reference year", mine.referenceYear == theirs.referenceYear),
            ("currency", mine.reportingCurrency == theirs.reportingCurrency),
            ("period", scope.period == other.scope.period),
            ("vintage", scope.vintage == other.scope.vintage),
            ("income basis", meaning.incomeBasis == other.meaning.incomeBasis),
            ("cohort", meaning.cohort == other.meaning.cohort),
            ("components", meaning.components == other.meaning.components),
            ("price basis", meaning.priceBasis == other.meaning.priceBasis),
            ("normalization", meaning.normalization == other.meaning.normalization),
            ("unit", unit == other.unit),
        ]
        return fields.first { !$0.1 }?.0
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
        // A contract ties its unit kind to its metric, so equal metrics also give equal unit kinds.
        guard factor.isPositive, !authorization.isEmpty,
            source.scope.definition.metric == target.scope.definition.metric
        else {
            throw DomainValidationError.invalidValue("statistical transform")
        }
        self.source = source
        self.target = target
        self.factor = factor
        self.authorization = authorization
    }
}
