public import Foundation

public struct ExchangeRateBasis: Hashable, DomainEntity {
    public static let stableTag = "ExchangeRateBasis"
    public let id: EntityID<ExchangeRateBasis>
    public let pair: CurrencyPair
    public let rate: ExactDecimal
    public let provenance: RateProvenance

    public init(
        id: EntityID<ExchangeRateBasis> = .init(), pair: CurrencyPair,
        rate: ExactDecimal, provenance: RateProvenance
    ) throws {
        guard rate.isPositive else { throw DomainValidationError.invalidValue("exchange rate") }
        guard pair.source.code != pair.destination.code else {
            throw DomainValidationError.invalidValue("same currency conversion")
        }
        self.id = id
        self.pair = pair
        self.rate = rate
        self.provenance = provenance
    }
}

public struct CurrencyPair: Hashable, Sendable {
    public let source: Currency
    public let destination: Currency
    public init(source: Currency, destination: Currency) {
        self.source = source
        self.destination = destination
    }
}

public struct RateProvenance: Hashable, Sendable {
    public let source: String
    public let date: FinancialDate
    public let observedAt: Date?
    public let manualOverride: Bool
    public init(source: String, date: FinancialDate, observedAt: Date? = nil, manualOverride: Bool = false) throws {
        guard !source.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw DomainValidationError.invalidValue("rate source")
        }
        if let observedAt, !observedAt.timeIntervalSince1970.isFinite {
            throw DomainValidationError.invalidValue("rate observation time")
        }
        self.source = source
        self.date = date
        self.observedAt = observedAt
        self.manualOverride = manualOverride
    }
}
