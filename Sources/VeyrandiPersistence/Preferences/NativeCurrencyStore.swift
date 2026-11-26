public import Foundation
import SwiftData
import Synchronization
public import VeyrandiApplication
public import VeyrandiCore

@Model
final class StoredCurrencyPreferences {
    @Attribute(.unique) var id: String
    var contents: Data
    init(contents: Data) { id = "currency"; self.contents = contents }
}

@Model
final class StoredManualRate {
    @Attribute(.unique) var id: UUID
    var position: Int
    var contents: Data

    init(_ fact: NativeManualRateFact, position: Int) throws {
        id = fact.basis.id.rawValue
        self.position = position
        contents = try JSONEncoder().encode(NativeCurrencyWirePreferences.Fact(fact))
    }

    func fact() throws -> NativeManualRateFact {
        let fact = try JSONDecoder().decode(NativeCurrencyWirePreferences.Fact.self, from: contents).value()
        guard fact.basis.id.rawValue == id else { throw LedgerPersistenceError.invalidArchive }
        return fact
    }
}

public actor SwiftDataCurrencyStore: NativeCurrencyStore {
    private let container: ModelContainer
    private let gate: LedgerStoreGate

    public init(storeURL: URL, storageAllowsSave: Bool = true) throws {
        gate = LedgerStoreGate.forStore(storeURL)
        let schema = Schema([StoredCurrencyPreferences.self, StoredManualRate.self])
        let configuration = ModelConfiguration(
            "CurrencyPreferences", schema: schema, url: storeURL, allowsSave: storageAllowsSave,
            cloudKitDatabase: .none)
        container = try ModelContainer(for: schema, configurations: [configuration])
    }

    public func read() throws -> NativeCurrencyPreferences {
        try gate.criticalSection.withLock { _ in try load(makeContext()).value }
    }

    public func chooseReportingCurrency(
        _ currency: Currency, expectedRevision: Revision
    ) throws -> NativeCurrencyPreferences {
        try gate.criticalSection.withLock { _ in
            try Task.checkCancellation()
            let context = makeContext(), current = try load(context)
            guard current.value.revision == expectedRevision else { throw DomainValidationError.conflict }
            guard current.value.reportingCurrency != currency else { return current.value }
            let accepted = try NativeCurrencyPreferences(
                reportingCurrency: currency, facts: current.value.facts, feedState: current.value.feedState,
                revision: expectedRevision.advanced())
            try save(accepted, row: current.row, context: context)
            return accepted
        }
    }

    public func retainManualRate(
        _ fact: NativeManualRateFact, expectedRevision: Revision
    ) throws -> NativeCurrencyPreferences {
        try gate.criticalSection.withLock { _ in
            try Task.checkCancellation()
            let context = makeContext(), current = try load(context)
            if let retained = current.value.facts.first(where: { $0.basis.id == fact.basis.id }) {
                guard retained == fact else { throw DomainValidationError.conflict }
                return current.value
            }
            guard current.value.revision == expectedRevision else { throw DomainValidationError.conflict }
            let accepted = try NativeCurrencyPreferences(
                reportingCurrency: current.value.reportingCurrency, facts: current.value.facts + [fact],
                feedState: current.value.feedState, revision: expectedRevision.advanced())
            context.insert(try StoredManualRate(fact, position: current.value.facts.count))
            try save(accepted, row: current.row, context: context)
            return accepted
        }
    }

    public func saveFeed(
        _ state: NativeRateFeedState?, expectedRevision: Revision
    ) throws -> NativeCurrencyPreferences {
        try gate.criticalSection.withLock { _ in
            try Task.checkCancellation()
            let context = makeContext(), current = try load(context)
            guard current.value.revision == expectedRevision else { throw DomainValidationError.conflict }
            let accepted = try NativeCurrencyPreferences(
                reportingCurrency: current.value.reportingCurrency, facts: current.value.facts, feedState: state,
                revision: expectedRevision.advanced())
            try save(accepted, row: current.row, context: context)
            return accepted
        }
    }

    private func makeContext() -> ModelContext {
        let context = ModelContext(container)
        context.autosaveEnabled = false
        return context
    }

    private func save(
        _ value: NativeCurrencyPreferences, row: StoredCurrencyPreferences?, context: ModelContext
    ) throws {
        let wire = NativeCurrencyWirePreferences(value, includeFacts: false)
        guard try wire.value(facts: value.facts) == value else { throw LedgerPersistenceError.invalidArchive }
        let bytes = try JSONEncoder().encode(wire)
        if let row { row.contents = bytes } else { context.insert(StoredCurrencyPreferences(contents: bytes)) }
        do { try Task.checkCancellation(); try context.save() } catch { context.rollback(); throw error }
    }

    private func load(_ context: ModelContext) throws -> (
        value: NativeCurrencyPreferences, row: StoredCurrencyPreferences?
    ) {
        let rows = try context.fetch(FetchDescriptor<StoredCurrencyPreferences>())
        guard rows.count <= 1 else { throw LedgerPersistenceError.invalidArchive }
        guard let row = rows.first else {
            guard try context.fetchCount(FetchDescriptor<StoredManualRate>()) == 0 else {
                throw LedgerPersistenceError.invalidArchive
            }
            return (try .init(), nil)
        }
        guard row.id == "currency" else { throw LedgerPersistenceError.invalidArchive }
        let header = try JSONDecoder().decode(NativeCurrencyWirePreferences.self, from: row.contents)
        guard header.facts.isEmpty else { throw LedgerPersistenceError.invalidArchive }
        let records = try context.fetch(FetchDescriptor<StoredManualRate>(sortBy: [SortDescriptor(\.position)]))
        let facts = try records.enumerated().map { index, record in
            guard record.position == index else { throw LedgerPersistenceError.invalidArchive }
            return try record.fact()
        }
        return (try header.value(facts: facts), row)
    }
}
