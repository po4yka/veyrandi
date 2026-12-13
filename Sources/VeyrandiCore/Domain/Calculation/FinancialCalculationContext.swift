import Foundation

public struct FinancialCalculationContext: Hashable, Sendable {
    public let basis: CalculationReadBasis
    public let cutoff: FinancialDate
    public let reportingCurrency: Currency
    public let rates: [ExchangeRateBasis]
    public let inputs: [CalculationInputRevision]
    public let exchangePolicy: ExchangeSelectionPolicy?
    private let rateIndex: ExchangeRateIndex

    public init(
        basis: CalculationReadBasis, cutoff: FinancialDate, reportingCurrency: Currency,
        rates: [ExchangeRateBasis] = [], inputs: [CalculationInputRevision] = []
    ) throws {
        try DomainValidation.unique(rates.map(\.id))
        self.basis = basis
        self.cutoff = cutoff
        self.reportingCurrency = reportingCurrency
        let orderedRates = rates.sorted { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }
        self.rates = orderedRates
        rateIndex = ExchangeRateIndex(orderedRates)
        exchangePolicy = nil
        self.inputs = try Self.ordered(Self.checked(inputs[...], spaceID: basis.spaceID))
    }

    private static func checked(
        _ inputs: ArraySlice<CalculationInputRevision>, spaceID: SpaceID
    ) throws -> [CalculationInputRevision] {
        guard inputs.count <= 100000 else { throw DomainValidationError.outOfRange("financial inputs") }
        try DomainValidation.unique(inputs.map(\.reference))
        for input in inputs {
            try input.reference.require(spaceID: spaceID)
            try DomainValidation.unique(input.values.map(\.fieldName))
            for field in input.values { try field.datum?.requireScope(spaceID) }
        }
        return inputs.map {
            CalculationInputRevision(
                reference: $0.reference, revision: $0.revision,
                values: $0.values.sorted { $0.fieldName < $1.fieldName })
        }
    }

    public func capturing(_ records: [CalculationInputRevision]) throws -> Self {
        guard records.count <= 100000 else { throw DomainValidationError.outOfRange("financial inputs") }
        let captured = try capturingLedger(records)
        guard captured.inputs.count <= 100000 || captured.inputs.count == inputs.count else {
            throw DomainValidationError.outOfRange("financial inputs")
        }
        return captured
    }

    private static func ordered(_ inputs: [CalculationInputRevision]) -> [CalculationInputRevision] {
        inputs.map { (key: $0.reference.calculationOrder, input: $0) }.sorted { $0.key < $1.key }.map(\.input)
    }

    func capturingLedger(_ records: [CalculationInputRevision]) throws -> Self {
        guard !records.isEmpty else { return self }
        let validated = try mergedInputs(records)
        var checked: [CalculationInputRevision] = []
        checked.reserveCapacity(validated.count)
        for start in stride(from: 0, to: validated.count, by: 100000) {
            try Task.checkCancellation()
            let batch = validated[start..<min(start + 100000, validated.count)]
            checked += try Self.checked(batch, spaceID: basis.spaceID)
        }
        return Self(base: self, exchangePolicy: exchangePolicy, inputs: Self.ordered(checked))
    }

    private func mergedInputs(_ records: [CalculationInputRevision]) throws -> [CalculationInputRevision] {
        var merged = Dictionary(uniqueKeysWithValues: inputs.map { ($0.reference, $0) })
        for record in records {
            try DomainValidation.unique(record.values.map(\.fieldName))
            if let retained = merged[record.reference] {
                guard retained.revision == record.revision else { throw DomainValidationError.conflict }
                var fields = Dictionary(uniqueKeysWithValues: retained.values.map { ($0.fieldName, $0) })
                for field in record.values {
                    if let old = fields[field.fieldName], old != field { throw DomainValidationError.conflict }
                    fields[field.fieldName] = field
                }
                merged[record.reference] = .init(
                    reference: record.reference, revision: record.revision,
                    values: fields.values.sorted { $0.fieldName < $1.fieldName })
            } else {
                merged[record.reference] = record
            }
        }
        return Array(merged.values)
    }

    public func applying(exchangePolicy: ExchangeSelectionPolicy?) -> Self {
        Self(base: self, exchangePolicy: exchangePolicy, inputs: inputs)
    }

    private init(base: Self, exchangePolicy: ExchangeSelectionPolicy?, inputs: [CalculationInputRevision]) {
        basis = base.basis; cutoff = base.cutoff; reportingCurrency = base.reportingCurrency
        rates = base.rates; rateIndex = base.rateIndex; self.inputs = inputs; self.exchangePolicy = exchangePolicy
    }

    public func requireCurrent(_ current: CalculationReadBasis) throws {
        guard basis == current else { throw DomainValidationError.conflict }
    }

    func selectedRate(pair: CurrencyPair, asOf: FinancialDate) throws -> SelectedExchangeRate? {
        try ExchangeSelection.select(
            pair: pair, asOf: asOf, validatedRates: rateIndex.candidates(for: pair), policy: exchangePolicy)
    }

    public func converted(_ money: Money, to currency: Currency? = nil) throws -> ExactQuantity? {
        let target = currency ?? reportingCurrency
        if money.currency == target { return MoneyCalculations.quantity(money) }
        guard
            let selected = try selectedRate(
                pair: CurrencyPair(source: money.currency, destination: target), asOf: cutoff)
        else { return nil }
        return ExactQuantity(
            value: try ExactRational(money.amount).multiplied(by: selected.multiplier), unit: .money(target))
    }
}

public struct FinancialCalculationResult<Value: Hashable & Sendable>: Hashable, Sendable {
    public let context: FinancialCalculationContext
    public let formula: String
    public let version: Revision
    public let value: Value?
    public let gaps: [String]

    public init(
        context: FinancialCalculationContext, formula: String, version: Revision = .initial,
        value: Value?, gaps: [String] = []
    ) throws {
        try DomainValidation.name(formula)
        self.context = context
        self.formula = formula
        self.version = version
        self.value = value
        self.gaps = Array(Set(gaps)).sorted()
    }

    public var coverage: CalculationCoverage {
        guard value != nil else {
            return .unavailable(reason: gaps.isEmpty ? "No calculable value" : gaps.joined(separator: "; "))
        }
        return gaps.isEmpty ? .complete : .partial(missing: gaps)
    }

    public func requireCurrent(_ current: CalculationReadBasis) throws { try context.requireCurrent(current) }
}
