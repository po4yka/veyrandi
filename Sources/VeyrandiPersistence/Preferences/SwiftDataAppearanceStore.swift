public import Foundation
import SwiftData
import Synchronization
public import VeyrandiApplication
public import VeyrandiCore

@Model
final class StoredAppearancePreferences {
    @Attribute(.unique) var id: String
    var contents: Data
    init(contents: Data) { id = "appearance"; self.contents = contents }
}

/// Person-owned current-format appearance choices, separate from ledger data and authority.
public actor SwiftDataAppearanceStore: NativeAppearanceStore {
    private let container: ModelContainer
    private let gate: LedgerStoreGate

    public init(storeURL: URL, storageAllowsSave: Bool = true) throws {
        gate = LedgerStoreGate.forStore(storeURL)
        let schema = Schema([StoredAppearancePreferences.self])
        let configuration = ModelConfiguration(
            "AppearancePreferences", schema: schema, url: storeURL, allowsSave: storageAllowsSave,
            cloudKitDatabase: .none)
        container = try ModelContainer(for: schema, configurations: [configuration])
    }

    public func read() async throws -> NativeAppearancePreferences {
        try gate.criticalSection.withLock { _ in try load(makeContext()).value }
    }

    public func save(
        _ value: NativeAppearancePreferences, expectedRevision: Revision
    ) async throws -> NativeAppearancePreferences {
        try gate.criticalSection.withLock { _ in
            try Task.checkCancellation()
            let context = makeContext()
            let current = try load(context)
            guard value.revision == expectedRevision, current.value.revision == expectedRevision else {
                throw DomainValidationError.conflict
            }
            let accepted = NativeAppearancePreferences(
                mode: value.mode, palette: value.palette, haptics: value.haptics,
                revision: try current.value.revision.advanced())
            let wire = AppearanceWirePreferences(accepted)
            guard try wire.value() == accepted else { throw LedgerPersistenceError.invalidArchive }
            let bytes = try JSONEncoder().encode(wire)
            if let row = current.row {
                row.contents = bytes
            } else {
                context.insert(StoredAppearancePreferences(contents: bytes))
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
        value: NativeAppearancePreferences, row: StoredAppearancePreferences?
    ) {
        let rows = try context.fetch(FetchDescriptor<StoredAppearancePreferences>())
        guard rows.count <= 1 else { throw LedgerPersistenceError.invalidArchive }
        guard let row = rows.first else { return (NativeAppearancePreferences(), nil) }
        guard row.id == "appearance" else { throw LedgerPersistenceError.invalidArchive }
        return (try JSONDecoder().decode(AppearanceWirePreferences.self, from: row.contents).value(), row)
    }
}
