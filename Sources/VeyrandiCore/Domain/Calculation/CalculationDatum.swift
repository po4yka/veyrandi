public enum CalculationDatum: Hashable, Sendable {
    case quantity(ExactQuantity), ratio(ExactRatio), rate(ExchangeRateBasis), price(PriceBasis)
    case date(FinancialDate), label(String), missing(Set<CalculationGap>)

    func requireScope(_ spaceID: SpaceID) throws {
        switch self {
        case .quantity(let quantity): try quantity.unit.requireCalculationScope(spaceID)
        case .ratio(let ratio):
            try ratio.numeratorUnit.requireCalculationScope(spaceID)
            try ratio.denominatorUnit.requireCalculationScope(spaceID)
        case .missing(let gaps):
            guard !gaps.isEmpty else { throw DomainValidationError.invalidValue("empty calculation gap") }
            for gap in gaps {
                try gap.reference.require(spaceID: spaceID)
                if case .missingDependency(_, let dependency) = gap { try dependency.require(spaceID: spaceID) }
            }
        default: break
        }
    }

    var missing: Set<CalculationGap> {
        if case .missing(let gaps) = self { return gaps }
        return []
    }
}

extension NumericUnit {
    func requireCalculationScope(_ spaceID: SpaceID) throws {
        if case .asset(let reference) = self { try reference.require(spaceID: spaceID) }
    }
}

extension CalculationInputValue {
    /// The datum of a captured value, or `nil` for a declared-missing field, which is a gap and not a value.
    var datum: CalculationDatum? {
        switch self {
        case .money(_, let value):
            return .quantity(ExactQuantity(value: ExactRational(value.amount), unit: .money(value.currency)))
        case .quantity(_, let value): return .quantity(ExactQuantity(value: ExactRational(value), unit: .scalar))
        case .exact(_, let value): return .quantity(value)
        case .ratio(_, let value): return .ratio(value)
        case .rate(_, let value): return .rate(value)
        case .price(_, let value): return .price(value)
        case .date(_, let value): return .date(value)
        case .label(_, let value): return .label(value)
        case .missing: return nil
        }
    }
}
