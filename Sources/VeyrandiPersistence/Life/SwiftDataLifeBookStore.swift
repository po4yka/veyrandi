public import Foundation
import SwiftData
import Synchronization
public import VeyrandiApplication
public import VeyrandiCore

@Model
final class StoredLifeBook {
    @Attribute(.unique) var id: String
    var contents: Data
    init(id: String, contents: Data) { self.id = id; self.contents = contents }
}

/// The life tools of one book: shopping lists, weekend windows, businesses, and plans. It is separate from the
/// ledger; a shopping checkout records its expense through a reviewed ledger command.
public actor SwiftDataLifeBookStore: NativeLifeBookStore {
    private let container: ModelContainer
    private let gate: LedgerStoreGate
    private let key: String

    public init(storeURL: URL, spaceID: SpaceID, storageAllowsSave: Bool = true) throws {
        gate = LedgerStoreGate.forStore(storeURL)
        key = spaceID.rawValue.uuidString
        let schema = Schema([StoredLifeBook.self])
        let configuration = ModelConfiguration(
            "LifeTools", schema: schema, url: storeURL, allowsSave: storageAllowsSave, cloudKitDatabase: .none)
        container = try ModelContainer(for: schema, configurations: [configuration])
    }

    public func read() async throws -> NativeLifeBook {
        try gate.criticalSection.withLock { _ in try load(makeContext()).value }
    }

    public func save(_ book: NativeLifeBook, expectedRevision: Int) async throws -> NativeLifeBook {
        try gate.criticalSection.withLock { _ in
            try Task.checkCancellation()
            let context = makeContext()
            let current = try load(context)
            guard book.revision == expectedRevision, current.value.revision == expectedRevision else {
                throw DomainValidationError.conflict
            }
            let accepted = book.with(revision: expectedRevision + 1)
            try accepted.validate()
            let bytes = try JSONEncoder().encode(LifeWireBook(accepted))
            if let row = current.row {
                row.contents = bytes
            } else {
                context.insert(StoredLifeBook(id: key, contents: bytes))
            }
            do { try Task.checkCancellation(); try context.save() } catch { context.rollback(); throw error }
            return accepted
        }
    }

    /// Writes the book of a restored space into a fresh store. A store that already holds a book is a conflict.
    static func install(_ book: NativeLifeBook, storeURL: URL, spaceID: SpaceID) throws {
        let store = try SwiftDataLifeBookStore(storeURL: storeURL, spaceID: spaceID)
        try store.gate.criticalSection.withLock { _ in
            let context = store.makeContext()
            guard try context.fetch(FetchDescriptor<StoredLifeBook>()).isEmpty else {
                throw DomainValidationError.conflict
            }
            let initial = book.with(revision: 0)
            try initial.validate()
            context.insert(StoredLifeBook(id: store.key, contents: try JSONEncoder().encode(LifeWireBook(initial))))
            try context.save()
        }
    }

    nonisolated private func makeContext() -> ModelContext {
        let context = ModelContext(container)
        context.autosaveEnabled = false
        return context
    }

    private func load(_ context: ModelContext) throws -> (value: NativeLifeBook, row: StoredLifeBook?) {
        let rows = try context.fetch(FetchDescriptor<StoredLifeBook>())
        guard rows.count <= 1 else { throw LedgerPersistenceError.invalidArchive }
        guard let row = rows.first else { return (.empty, nil) }
        guard row.id == key else { throw LedgerPersistenceError.invalidArchive }
        return (try JSONDecoder().decode(LifeWireBook.self, from: row.contents).value(), row)
    }
}
