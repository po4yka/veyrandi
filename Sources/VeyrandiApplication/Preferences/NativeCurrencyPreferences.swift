public import VeyrandiCore

/// One immutable manual observation and its explicit correction link.
public struct NativeManualRateFact: Hashable, Sendable {
    public let basis: ExchangeRateBasis
    public let replacesID: EntityID<ExchangeRateBasis>?

    public init(basis: ExchangeRateBasis, replacesID: EntityID<ExchangeRateBasis>? = nil) throws {
        guard basis.provenance.manualOverride, basis.provenance.source == "Manual", replacesID != basis.id else {
            throw DomainValidationError.invalidValue("manual rate fact")
        }
        self.basis = basis
        self.replacesID = replacesID
    }
}

/// Person-owned reporting choice and retained facts. No account or interface locale selects a currency.
public struct NativeCurrencyPreferences: Hashable, Sendable {
    public let reportingCurrency: Currency?
    public let facts: [NativeManualRateFact]
    public let revision: Revision

    public init(
        reportingCurrency: Currency? = nil, facts: [NativeManualRateFact] = [], revision: Revision = .initial
    ) throws {
        var active: [ExchangeRateBasis] = []
        var identities: Set<EntityID<ExchangeRateBasis>> = []
        for fact in facts {
            guard identities.insert(fact.basis.id).inserted else { throw DomainValidationError.conflict }
            if let previous = fact.replacesID {
                guard let index = active.firstIndex(where: { $0.id == previous }),
                    active[index].pair == fact.basis.pair,
                    active[index].provenance.date == fact.basis.provenance.date
                else { throw DomainValidationError.conflict }
                active.remove(at: index)
            }
            guard
                !active.contains(where: {
                    $0.pair == fact.basis.pair && $0.provenance.date == fact.basis.provenance.date
                })
            else { throw DomainValidationError.conflict }
            active.append(fact.basis)
        }
        self.reportingCurrency = reportingCurrency
        self.facts = facts
        self.revision = revision
    }

    public var activeRates: [ExchangeRateBasis] {
        let replaced = Set(facts.compactMap(\.replacesID))
        return facts.map(\.basis).filter { !replaced.contains($0.id) }
    }
}

public protocol NativeCurrencyStore: Sendable {
    func read() async throws -> NativeCurrencyPreferences
    func chooseReportingCurrency(_ currency: Currency, expectedRevision: Revision) async throws
        -> NativeCurrencyPreferences
    func retainManualRate(_ fact: NativeManualRateFact, expectedRevision: Revision) async throws
        -> NativeCurrencyPreferences
}
