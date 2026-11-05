public import Foundation
import SwiftData
import Synchronization
public import VeyrandiApplication
public import VeyrandiCore

@Model
final class StoredInterfacePreferences {
    @Attribute(.unique) var id: String
    var contents: Data
    init(contents: Data) { id = "interface"; self.contents = contents }
}

/// Person-owned current-format interface choices, separate from ledger data and authority.
public actor SwiftDataInterfaceStore: NativeInterfaceStore {
    private let container: ModelContainer
    private let gate: LedgerStoreGate

    public init(storeURL: URL, storageAllowsSave: Bool = true) throws {
        gate = LedgerStoreGate.forStore(storeURL)
        let schema = Schema([StoredInterfacePreferences.self])
        let configuration = ModelConfiguration(
            "InterfacePreferences", schema: schema, url: storeURL, allowsSave: storageAllowsSave,
            cloudKitDatabase: .none)
        container = try ModelContainer(for: schema, configurations: [configuration])
    }

    public func read() async throws -> NativeInterfacePreferences {
        try gate.criticalSection.withLock { _ in try load(makeContext()).value }
    }

    public func save(
        _ value: NativeInterfacePreferences, expectedRevision: Revision
    ) async throws -> NativeInterfacePreferences {
        try gate.criticalSection.withLock { _ in
            try Task.checkCancellation()
            let context = makeContext()
            let current = try load(context)
            guard value.revision == expectedRevision, current.value.revision == expectedRevision else {
                throw DomainValidationError.conflict
            }
            let accepted = try NativeInterfacePreferences(
                language: value.language, regionCode: value.regionCode, weekStart: value.weekStart,
                revision: current.value.revision.advanced())
            let wire = InterfaceWirePreferences(accepted)
            guard try wire.value() == accepted else { throw LedgerPersistenceError.invalidArchive }
            let bytes = try JSONEncoder().encode(wire)
            if let row = current.row {
                row.contents = bytes
            } else {
                context.insert(StoredInterfacePreferences(contents: bytes))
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
        value: NativeInterfacePreferences, row: StoredInterfacePreferences?
    ) {
        let rows = try context.fetch(FetchDescriptor<StoredInterfacePreferences>())
        guard rows.count <= 1 else { throw LedgerPersistenceError.invalidArchive }
        guard let row = rows.first else { return (try NativeInterfacePreferences(), nil) }
        guard row.id == "interface" else { throw LedgerPersistenceError.invalidArchive }
        return (try JSONDecoder().decode(InterfaceWirePreferences.self, from: row.contents).value(), row)
    }
}
