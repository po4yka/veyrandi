public import Foundation

public struct FXContributor: Hashable, Sendable {
    public let provider: String
    public let date: FinancialDate
    public let rate: ExactDecimal
    public let excluded: Bool

    public init(provider: String, date: FinancialDate, rate: ExactDecimal, excluded: Bool = false) throws {
        guard !provider.isEmpty, rate.isPositive else { throw FXError.invalidResponse }
        self.provider = provider
        self.date = date
        self.rate = rate
        self.excluded = excluded
    }
}

public struct FXQuote: Hashable, Sendable {
    public let base: String
    public let quote: String
    public let value: ExactDecimal
    public let nominal: ExactDecimal

    public init(base: String, quote: String, value: ExactDecimal, nominal: ExactDecimal = .one) throws {
        _ = try Currency(code: base)
        _ = try Currency(code: quote)
        guard base != quote, value.isPositive, nominal.isPositive else { throw FXError.invalidResponse }
        self.base = base; self.quote = quote; self.value = value; self.nominal = nominal
    }
    public var multiplier: ExactRational {
        get throws { try ExactRational(numerator: value, denominator: nominal) }
    }
}

public enum FXDateRole: String, Sendable { case effective, observation, reporting }

public struct FXPublication: Hashable, Sendable {
    public let instant: Date?
    public let rawDate: String?
    public let dateRole: FXDateRole
    public let seriesIdentifier: String?
    public init(
        instant: Date? = nil, rawDate: String? = nil, dateRole: FXDateRole = .effective,
        seriesIdentifier: String? = nil
    ) throws {
        guard instant.map({ $0.timeIntervalSince1970.isFinite }) ?? true else { throw FXError.invalidResponse }
        self.instant = instant; self.rawDate = rawDate
        self.dateRole = dateRole; self.seriesIdentifier = seriesIdentifier
    }
}

public struct FXEvidence: Hashable, Sendable {
    public let provider: String
    public let referenceDate: FinancialDate
    public let kind: FXRateKind
    public let publication: FXPublication?
    public let contributors: [FXContributor]

    public init(
        provider: String, referenceDate: FinancialDate, kind: FXRateKind,
        publication: FXPublication? = nil, contributors: [FXContributor] = []
    ) throws {
        guard !provider.isEmpty else { throw FXError.invalidResponse }
        self.provider = provider; self.referenceDate = referenceDate; self.kind = kind
        self.publication = publication; self.contributors = contributors
    }
}

extension FXEvidence {
    /// The date used to judge how old the rate is. A blend is no fresher than its stalest input, so for the
    /// blended kind it is the oldest non-excluded contributor date, capped at the reference date.
    public var freshnessDate: FinancialDate {
        guard kind == .blendedReference,
            let oldest = contributors.filter({ !$0.excluded }).map(\.date).min()
        else { return referenceDate }
        return min(referenceDate, oldest)
    }
}

public struct FXObservation: Hashable, Sendable {
    public let source: FXSource
    public let quote: FXQuote
    public let evidence: FXEvidence
    public init(source: FXSource, quote: FXQuote, evidence: FXEvidence) {
        self.source = source; self.quote = quote; self.evidence = evidence
    }

    /// An order on observations: provider, pair, kind, the published value and nominal, then the publication
    /// evidence (instant, raw date, series, date role) and the contributor count. Rows that still compare equal
    /// differ only in contributor detail beyond the count; they carry the same rate, so either one is a valid choice.
    static func ordersBefore(_ lhs: Self, _ rhs: Self) -> Bool {
        func key(_ row: Self) -> [String] {
            [row.evidence.provider, row.quote.base, row.quote.quote, row.evidence.kind.rawValue]
        }
        let (leftKey, rightKey) = (key(lhs), key(rhs))
        if leftKey != rightKey { return leftKey.lexicographicallyPrecedes(rightKey) }
        if lhs.quote.value != rhs.quote.value { return lhs.quote.value < rhs.quote.value }
        if lhs.quote.nominal != rhs.quote.nominal { return lhs.quote.nominal < rhs.quote.nominal }
        let (left, right) = (lhs.evidence.publication, rhs.evidence.publication)
        if (left?.instant) != (right?.instant) {
            return (left?.instant ?? .distantPast) < (right?.instant ?? .distantPast)
        }
        let (leftText, rightText) = (
            [left?.rawDate, left?.seriesIdentifier, left?.dateRole.rawValue],
            [right?.rawDate, right?.seriesIdentifier, right?.dateRole.rawValue]
        )
        if leftText != rightText {
            return leftText.map { $0 ?? "" }.lexicographicallyPrecedes(rightText.map { $0 ?? "" })
        }
        return lhs.evidence.contributors.count < rhs.evidence.contributors.count
    }
}

public struct FXUnmappedCurrency: Hashable, Sendable {
    public let identifier: String
    public let reason: String
    public let value: ExactDecimal?
    public let date: FinancialDate?
    public init(identifier: String, reason: String, value: ExactDecimal? = nil, date: FinancialDate? = nil) {
        self.identifier = identifier; self.reason = reason; self.value = value; self.date = date
    }
}

public struct FXTable: Hashable, Sendable {
    public let source: FXSource
    public let observations: [FXObservation]
    public let retrievedAt: Date
    public let nextUpdateAt: Date?
    public let unmapped: [FXUnmappedCurrency]

    public init(
        source: FXSource, observations: [FXObservation], retrievedAt: Date,
        nextUpdateAt: Date? = nil, unmapped: [FXUnmappedCurrency] = []
    ) throws {
        guard retrievedAt.timeIntervalSince1970.isFinite,
            nextUpdateAt.map({ $0.timeIntervalSince1970.isFinite }) ?? true,
            observations.allSatisfy({ $0.source == source })
        else { throw FXError.invalidResponse }
        guard Set(observations).count == observations.count else { throw FXError.conflict }
        // Keep the first quote per identity; compare exact rationals only when a later quote differs as published.
        var firstQuotes: [FXQuoteIdentity: FXQuote] = [:]
        for row in observations {
            let key = FXQuoteIdentity(
                provider: row.evidence.provider, pair: row.quote.base + row.quote.quote,
                date: row.evidence.referenceDate, kind: row.evidence.kind)
            guard let first = firstQuotes[key] else {
                firstQuotes[key] = row.quote
                continue
            }
            if first != row.quote, try first.multiplier != row.quote.multiplier { throw FXError.conflict }
        }
        self.source = source; self.observations = observations; self.retrievedAt = retrievedAt
        self.nextUpdateAt = nextUpdateAt; self.unmapped = unmapped
    }
}

private struct FXQuoteIdentity: Hashable {
    let provider: String
    let pair: String
    let date: FinancialDate
    let kind: FXRateKind
}
