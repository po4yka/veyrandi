public enum NetWorthPositionKind: Hashable, Sendable {
    case signedCash, ownedAsset, receivable, liability, fundingAssignment, goal
}
public struct EconomicPosition: Hashable, Sendable {
    public let identity: String
    public let spaceID: SpaceID
    public let kind: NetWorthPositionKind
    public let value: ExactQuantity?
    public init(identity: String, spaceID: SpaceID, kind: NetWorthPositionKind, value: ExactQuantity?) throws {
        try PlanningValidation.name(identity)
        if let value {
            guard case .money = value.unit else { throw DomainValidationError.currencyMismatch }
            if kind != .signedCash, value.value.isNegative {
                throw DomainValidationError.outOfRange("economic position")
            }
        }
        self.identity = identity
        self.spaceID = spaceID
        self.kind = kind
        self.value = value
    }
}
public struct NetWorthSummary: Hashable, Sendable {
    public let positions: [EconomicPosition]
    public let knownTotal: ExactQuantity
    public let identities: Set<String>
    public let missingIdentities: Set<String>
}
public enum NetWorthEngine {
    public static func evaluate(
        _ positions: [EconomicPosition], context: FinancialCalculationContext,
        currentBasis: CalculationReadBasis
    ) throws -> FinancialCalculationResult<NetWorthSummary> {
        try context.requireCurrent(currentBasis)
        guard positions.count <= 4096 else { throw DomainValidationError.outOfRange("economic positions") }
        var resolved: [String: ExactQuantity] = [:]
        var missing: Set<String> = []
        for position in positions {
            guard position.spaceID == context.basis.spaceID else { throw DomainValidationError.scopeMismatch }
            guard position.kind != .fundingAssignment && position.kind != .goal else { continue }
            guard let value = position.value, let converted = try convert(value, context: context) else {
                missing.insert(position.identity); continue
            }
            let signed = position.kind == .liability ? try converted.scaled(by: ExactRational.one.negated()) : converted
            if let previous = resolved[position.identity], previous != signed {
                throw DomainValidationError.invalidValue("conflicting economic identity")
            }
            resolved[position.identity] = signed
        }
        missing.subtract(resolved.keys)
        let total = try resolved.values.reduce(ExactQuantity(value: .zero, unit: .money(context.reportingCurrency))) {
            try $0.adding($1)
        }
        return try FinancialCalculationResult(
            context: context, formula: "economic-net-worth",
            value: NetWorthSummary(
                positions: positions, knownTotal: total, identities: Set(resolved.keys), missingIdentities: missing),
            gaps: missing.sorted().map { "unknown economic position: " + $0 })
    }

    private static func convert(_ value: ExactQuantity, context: FinancialCalculationContext) throws -> ExactQuantity? {
        guard case .money(let currency) = value.unit else { throw DomainValidationError.currencyMismatch }
        if currency == context.reportingCurrency { return value }
        guard let unit = try context.converted(Money(.one, currency: currency)) else { return nil }
        return try unit.scaled(by: value.value)
    }
}
