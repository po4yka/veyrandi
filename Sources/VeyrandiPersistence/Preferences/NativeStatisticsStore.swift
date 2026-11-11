public import Foundation
import SwiftData
import Synchronization
public import VeyrandiApplication
public import VeyrandiCore

@Model
final class StoredStatisticsPreferences {
    @Attribute(.unique) var id: String
    var contents: Data
    init(contents: Data) { id = "statistics"; self.contents = contents }
}

/// Personal facts of the device: the sources that are on, their last tables, the private income profile, and the
/// saved facts. It is local only and never syncs.
public actor SwiftDataStatisticsStore: NativeStatisticsStore {
    private let container: ModelContainer
    private let gate: LedgerStoreGate

    public init(storeURL: URL, storageAllowsSave: Bool = true) throws {
        gate = LedgerStoreGate.forStore(storeURL)
        let schema = Schema([StoredStatisticsPreferences.self])
        let configuration = ModelConfiguration(
            "StatisticsPreferences", schema: schema, url: storeURL, allowsSave: storageAllowsSave,
            cloudKitDatabase: .none)
        container = try ModelContainer(for: schema, configurations: [configuration])
    }

    public func read() throws -> NativeStatisticsPreferences {
        try gate.criticalSection.withLock { _ in try load(makeContext()).value }
    }

    public func save(
        _ value: NativeStatisticsPreferences, expectedRevision: Revision
    ) throws -> NativeStatisticsPreferences {
        try gate.criticalSection.withLock { _ in
            try Task.checkCancellation()
            let context = makeContext(), current = try load(context)
            guard current.value.revision == expectedRevision else { throw DomainValidationError.conflict }
            let accepted = try NativeStatisticsPreferences(
                sources: value.sources, profile: value.profile, facts: value.facts,
                revision: expectedRevision.advanced())
            let wire = NativeStatisticsWire(accepted)
            guard try wire.value() == accepted else { throw LedgerPersistenceError.invalidArchive }
            let bytes = try JSONEncoder().encode(wire)
            if let row = current.row {
                row.contents = bytes
            } else {
                context.insert(StoredStatisticsPreferences(contents: bytes))
            }
            do { try Task.checkCancellation(); try context.save() } catch { context.rollback(); throw error }
            return accepted
        }
    }

    private func makeContext() -> ModelContext {
        let context = ModelContext(container)
        context.autosaveEnabled = false
        return context
    }

    private func load(_ context: ModelContext) throws -> (
        value: NativeStatisticsPreferences, row: StoredStatisticsPreferences?
    ) {
        let rows = try context.fetch(FetchDescriptor<StoredStatisticsPreferences>())
        guard rows.count <= 1 else { throw LedgerPersistenceError.invalidArchive }
        guard let row = rows.first else { return (try .init(), nil) }
        guard row.id == "statistics" else { throw LedgerPersistenceError.invalidArchive }
        return (try JSONDecoder().decode(NativeStatisticsWire.self, from: row.contents).value(), row)
    }
}

/// The stored form. Exact values are decimal strings; an unknown word is an invalid archive.
struct NativeStatisticsWire: Codable, Equatable {
    struct Table: Codable, Equatable {
        let year: Int
        let deciles: [String]?
        let monthlyAverage: String?
        let release: String
        let retrievedAt: Date
    }

    struct Source: Codable, Equatable {
        let source: String
        let geography: String
        let table: Table?
        let checkedAt: Date?
    }

    struct Profile: Codable, Equatable {
        let monthlyHouseholdIncome: String
        let currency: String
        let adults: Int
        let children: Int
    }

    struct Fact: Codable, Equatable {
        let id: UUID
        let source: String
        let geography: String
        let year: Int
        let release: String
        let lower: Int?
        let upper: Int?
        let timesAverage: String?
        let savedAt: Date
    }

    let sources: [Source]
    let profile: Profile?
    let facts: [Fact]
    let revision: UInt64

    init(_ value: NativeStatisticsPreferences) {
        sources = value.sources.map { state in
            Source(
                source: state.source.rawValue, geography: state.geography,
                table: state.table.map { table in
                    var deciles: [String]?, average: String?
                    switch table.values {
                    case .deciles(let cuts): deciles = cuts.map(\.canonicalString)
                    case .monthlyAverage(let value): average = value.canonicalString
                    }
                    return Table(
                        year: table.year, deciles: deciles, monthlyAverage: average, release: table.release,
                        retrievedAt: table.retrievedAt)
                }, checkedAt: state.checkedAt)
        }
        profile = value.profile.map {
            Profile(
                monthlyHouseholdIncome: $0.monthlyHouseholdIncome.amount.canonicalString,
                currency: $0.monthlyHouseholdIncome.currency.code, adults: $0.adults,
                children: $0.children)
        }
        facts = value.facts.map { fact in
            var lower: Int?, upper: Int?, times: String?
            switch fact.fact {
            case .lowerIncomeShare(let low, let high): lower = low; upper = high
            case .timesAverage(let value): times = value.canonicalString
            }
            return Fact(
                id: fact.id, source: fact.source.rawValue, geography: fact.geography, year: fact.year,
                release: fact.release, lower: lower, upper: upper, timesAverage: times, savedAt: fact.savedAt)
        }
        revision = value.revision.rawValue
    }

    func value() throws -> NativeStatisticsPreferences {
        func source(_ word: String) throws -> NativeStatisticalSource {
            guard let value = NativeStatisticalSource(rawValue: word) else {
                throw LedgerPersistenceError.invalidArchive
            }
            return value
        }
        let states = try sources.map { stored in
            let kind = try source(stored.source)
            let table = try stored.table.map { table -> NativeStatisticalTable in
                let values: NativeStatisticalTable.Values
                switch (table.deciles, table.monthlyAverage) {
                case (let cuts?, nil): values = .deciles(try cuts.map { try ExactDecimal($0) })
                case (nil, let average?): values = .monthlyAverage(try ExactDecimal(average))
                default: throw LedgerPersistenceError.invalidArchive
                }
                return try NativeStatisticalTable(
                    source: kind, geography: stored.geography, year: table.year, values: values,
                    release: table.release, retrievedAt: table.retrievedAt)
            }
            return try NativeStatisticsSourceState(
                source: kind, geography: stored.geography, table: table, checkedAt: stored.checkedAt)
        }
        let facts = try facts.map { stored in
            let fact: NativeIncomeFact
            switch (stored.lower, stored.upper, stored.timesAverage) {
            case (let lower?, let upper?, nil):
                guard (0...100).contains(lower), (lower...100).contains(upper) else {
                    throw LedgerPersistenceError.invalidArchive
                }
                fact = .lowerIncomeShare(lower: lower, upper: upper)
            case (nil, nil, let times?): fact = .timesAverage(try ExactDecimal(times))
            default: throw LedgerPersistenceError.invalidArchive
            }
            return NativeRetainedFact(
                id: stored.id, source: try source(stored.source), geography: stored.geography, year: stored.year,
                release: stored.release, fact: fact, savedAt: stored.savedAt)
        }
        return try NativeStatisticsPreferences(
            sources: states,
            profile: try profile.map {
                try NativeIncomeProfile(
                    monthlyHouseholdIncome: Money(
                        ExactDecimal($0.monthlyHouseholdIncome), currency: Currency(code: $0.currency)),
                    adults: $0.adults,
                    children: $0.children)
            }, facts: facts, revision: Revision(revision))
    }
}
