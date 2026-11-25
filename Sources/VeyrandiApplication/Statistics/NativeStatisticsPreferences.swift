public import Foundation
public import VeyrandiCore

public struct NativeStatisticsSourceState: Hashable, Sendable {
    public let source: NativeStatisticalSource
    public let geography: String
    public let table: NativeStatisticalTable?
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

    public func currentFacts() throws -> [(table: NativeStatisticalTable, fact: NativeIncomeFact)] {
        guard let profile else { return [] }
        return try sources.compactMap { state in
            guard let table = state.table, table.source.currency == profile.monthlyHouseholdIncome.currency else {
                return nil
            }
            return (table, try NativeIncomePosition.fact(profile, table: table))
        }
    }

    public func isOld(_ fact: NativeRetainedFact) -> Bool {
        guard let table = state(fact.source)?.table else { return true }
        return table.geography != fact.geography || table.release != fact.release
    }
}

public protocol NativeStatisticsStore: Sendable {
    func read() async throws -> NativeStatisticsPreferences
    func save(_ value: NativeStatisticsPreferences, expectedRevision: Revision) async throws
        -> NativeStatisticsPreferences
}
