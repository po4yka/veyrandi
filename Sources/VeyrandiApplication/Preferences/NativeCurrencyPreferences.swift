public import Foundation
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
    /// The central-bank feed that the person turned on, with its retained rates. Nil while no feed is on.
    public let feedState: NativeRateFeedState?
    public let revision: Revision

    public var feed: NativeRateFeed? { feedState?.feed }
    public var feedRates: [ExchangeRateBasis] { feedState?.rates ?? [] }

    public init(
        reportingCurrency: Currency? = nil, facts: [NativeManualRateFact] = [],
        feedState: NativeRateFeedState? = nil, revision: Revision = .initial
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
        self.feedState = feedState
        self.revision = revision
    }

    /// The manual rates, then the feed rates. A manual rate of the same currencies and day wins over a feed rate.
    public var activeRates: [ExchangeRateBasis] {
        let replaced = Set(facts.compactMap(\.replacesID))
        let manual = facts.map(\.basis).filter { !replaced.contains($0.id) }
        let taken = Set(manual.map(Self.key))
        return manual + feedRates.filter { !taken.contains(Self.key($0)) }
    }

    /// The currencies in either order and the day of a rate.
    private static func key(_ rate: ExchangeRateBasis) -> String {
        [rate.pair.source.code, rate.pair.destination.code].sorted().joined(separator: "/") + " \(rate.provenance.date)"
    }
}

/// The feed that is on and the rates that it gave. Each rate comes from that feed, once for each pair and day.
public struct NativeRateFeedState: Hashable, Sendable {
    public let feed: NativeRateFeed
    public let rates: [ExchangeRateBasis]
    /// Rates older than this many days before the newest rate are not kept.
    public static let retentionDays = 400
    /// When the last successful read finished; nil before the first one.
    public let updatedAt: Date?
    /// When the last read started, also a failed one; the app reads at most once a day.
    public let checkedAt: Date?

    public init(
        feed: NativeRateFeed, rates: [ExchangeRateBasis] = [], updatedAt: Date? = nil, checkedAt: Date? = nil
    ) throws {
        let pairs = rates.map { "\($0.pair.source.code)/\($0.pair.destination.code) \($0.provenance.date)" }
        guard rates.allSatisfy({ NativeCurrencyPreferences.isFeedRate($0, of: feed) }), Set(pairs).count == pairs.count
        else { throw DomainValidationError.invalidValue("feed rates") }
        self.feed = feed; self.rates = rates; self.updatedAt = updatedAt; self.checkedAt = checkedAt ?? updatedAt
    }

    /// The same state after a read that failed at `instant`.
    public func checked(at instant: Date) throws -> Self {
        try .init(feed: feed, rates: rates, updatedAt: updatedAt, checkedAt: instant)
    }

    /// The rates of a new read added to the retained ones; a pair and day that is already retained stays.
    public func adding(_ read: [ExchangeRateBasis], at instant: Date) throws -> Self {
        func key(_ rate: ExchangeRateBasis) -> String {
            "\(rate.pair.source.code)/\(rate.pair.destination.code) \(rate.provenance.date)"
        }
        var seen = Set(rates.map(key))
        let all = rates + read.filter { seen.insert(key($0)).inserted }
        guard let newest = all.map(\.provenance.date).max() else {
            return try .init(feed: feed, rates: [], updatedAt: instant)
        }
        let kept = all.filter { $0.provenance.date.days(to: newest) <= Self.retentionDays }
        return try .init(feed: feed, rates: kept, updatedAt: instant)
    }
}

public protocol NativeCurrencyStore: Sendable {
    func read() async throws -> NativeCurrencyPreferences
    func chooseReportingCurrency(_ currency: Currency, expectedRevision: Revision) async throws
        -> NativeCurrencyPreferences
    func retainManualRate(_ fact: NativeManualRateFact, expectedRevision: Revision) async throws
        -> NativeCurrencyPreferences
    /// Replaces the feed state; nil turns the feed off and drops its rates.
    func saveFeed(_ state: NativeRateFeedState?, expectedRevision: Revision) async throws -> NativeCurrencyPreferences
}
