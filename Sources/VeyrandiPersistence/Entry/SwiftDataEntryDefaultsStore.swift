public import Foundation
import SwiftData
import Synchronization
public import VeyrandiApplication
public import VeyrandiCore

@Model
final class StoredEntryDefaults {
    @Attribute(.unique) var id: String
    var contents: Data
    init(contents: Data) { id = "entry-defaults"; self.contents = contents }
}

/// A separate current-format local preference store. It contains no inferred monetary currency.
public actor SwiftDataEntryDefaultsStore: NativeEntryDefaultsStore {
    private let container: ModelContainer
    private let gate: LedgerStoreGate

    public init(storeURL: URL, storageAllowsSave: Bool = true) throws {
        gate = LedgerStoreGate.forStore(storeURL)
        let schema = Schema([StoredEntryDefaults.self])
        let configuration = ModelConfiguration(
            "EntryDefaults", schema: schema, url: storeURL, allowsSave: storageAllowsSave, cloudKitDatabase: .none)
        container = try ModelContainer(for: schema, configurations: [configuration])
    }

    public func read() async throws -> NativeEntryDefaults {
        try gate.criticalSection.withLock { _ in try load(makeContext()).value }
    }

    public func save(_ value: NativeEntryDefaults, expectedRevision: Revision) async throws -> NativeEntryDefaults {
        try gate.criticalSection.withLock { _ in
            try Task.checkCancellation()
            let context = makeContext()
            let current = try load(context)
            guard value.revision == expectedRevision, current.value.revision == expectedRevision else {
                throw DomainValidationError.conflict
            }
            let accepted = try NativeEntryDefaults(
                mode: value.mode, defaultUnits: value.defaultUnits, revision: current.value.revision.advanced())
            let wire = EntryWireDefaults(accepted)
            guard try wire.value() == accepted else { throw LedgerPersistenceError.invalidArchive }
            let bytes = try JSONEncoder().encode(wire)
            if let row = current.row {
                row.contents = bytes
            } else {
                context.insert(StoredEntryDefaults(contents: bytes))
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

    private func load(_ context: ModelContext) throws -> (value: NativeEntryDefaults, row: StoredEntryDefaults?) {
        let rows = try context.fetch(FetchDescriptor<StoredEntryDefaults>())
        guard rows.count <= 1 else { throw LedgerPersistenceError.invalidArchive }
        guard let row = rows.first else { return (try NativeEntryDefaults(), nil) }
        guard row.id == "entry-defaults" else { throw LedgerPersistenceError.invalidArchive }
        return (try JSONDecoder().decode(EntryWireDefaults.self, from: row.contents).value(), row)
    }
}
