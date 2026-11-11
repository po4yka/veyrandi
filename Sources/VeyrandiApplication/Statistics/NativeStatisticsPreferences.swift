public import Foundation
public import VeyrandiCore

/// A source that the person turned on, the area they chose, and the last table that it gave.
public struct NativeStatisticsSourceState: Hashable, Sendable {
    public let source: NativeStatisticalSource
    public let geography: String
    public let table: NativeStatisticalTable?
    /// The last read, also a failed one; a source is read at most once a day.
    public let checkedAt: Date?

    public init(
        source: NativeStatisticalSource, geography: String, table: NativeStatisticalTable? = nil,
        checkedAt: Date? = nil
    ) throws {
        guard source.hasChannel, source.geographies.contains(geography),
            table.map({ $0.source == source && $0.geography == geography }) ?? true
        else { throw DomainValidationError.invalidValue("statistics source state") }
        self.source = source; self.geography = geography; self.table = table; self.checkedAt = checkedAt
    }
}

/// A fact that the person saved: a dated snapshot of its result with the release that it came from. It never
/// changes; a newer release or a source that is off marks it as old.
public struct NativeRetainedFact: Hashable, Sendable, Identifiable {
    public let id: UUID
    public let source: NativeStatisticalSource
    public let geography: String
    public let year: Int
    public let release: String
    public let fact: NativeIncomeFact
    public let savedAt: Date

    public init(
        id: UUID = UUID(), source: NativeStatisticalSource, geography: String, year: Int, release: String,
        fact: NativeIncomeFact, savedAt: Date
    ) {
        self.id = id; self.source = source; self.geography = geography; self.year = year; self.release = release
        self.fact = fact; self.savedAt = savedAt
    }
}

/// Personal facts of the device: the sources that are on, the private income profile, and the saved facts. Nothing
/// here leaves the device; a source request names only its series and area.
public struct NativeStatisticsPreferences: Hashable, Sendable {
    public let sources: [NativeStatisticsSourceState]
    public let profile: NativeIncomeProfile?
    public let facts: [NativeRetainedFact]
    public let revision: Revision

    public init(
        sources: [NativeStatisticsSourceState] = [], profile: NativeIncomeProfile? = nil,
        facts: [NativeRetainedFact] = [], revision: Revision = .initial
    ) throws {
        guard Set(sources.map(\.source)).count == sources.count, Set(facts.map(\.id)).count == facts.count else {
            throw DomainValidationError.invalidValue("statistics preferences")
        }
        self.sources = sources.sorted { $0.source.rawValue < $1.source.rawValue }
        self.profile = profile; self.facts = facts; self.revision = revision
    }

    public func state(_ source: NativeStatisticalSource) -> NativeStatisticsSourceState? {
        sources.first { $0.source == source }
    }

    /// The same preferences with `state` for its source, or without that source when `state` is nil. Turning a
    /// source off drops its table; saved facts stay and read as old.
    public func replacing(
        _ source: NativeStatisticalSource, with state: NativeStatisticsSourceState?
    ) throws -> Self {
        try .init(
            sources: sources.filter { $0.source != source } + (state.map { [$0] } ?? []), profile: profile,
            facts: facts, revision: revision)
    }

    public func with(profile: NativeIncomeProfile?) throws -> Self {
        try .init(sources: sources, profile: profile, facts: facts, revision: revision)
    }

    public func with(facts: [NativeRetainedFact]) throws -> Self {
        try .init(sources: sources, profile: profile, facts: facts, revision: revision)
    }

    /// The fact of the profile for each source that is on, has a table, and uses the currency of the income, in
    /// source order. No rate converts the income: a source in another currency has no fact.
    public func currentFacts() throws -> [(table: NativeStatisticalTable, fact: NativeIncomeFact)] {
        guard let profile else { return [] }
        return try sources.compactMap { state in
            guard let table = state.table, table.source.currency == profile.monthlyHouseholdIncome.currency else {
                return nil
            }
            return (table, try NativeIncomePosition.fact(profile, table: table))
        }
    }

    /// True when the source of a saved fact is off, has another area, or has a newer release.
    public func isOld(_ fact: NativeRetainedFact) -> Bool {
        guard let table = state(fact.source)?.table else { return true }
        return table.geography != fact.geography || table.release != fact.release
    }
}

/// Keeps the personal facts of the device. Each write checks the revision that the caller read.
public protocol NativeStatisticsStore: Sendable {
    func read() async throws -> NativeStatisticsPreferences
    func save(_ value: NativeStatisticsPreferences, expectedRevision: Revision) async throws
        -> NativeStatisticsPreferences
}
