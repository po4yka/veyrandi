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

public actor SwiftDataLifeBookStore: NativeLifeBookStore {
    private let container: ModelContainer
    private let linked: NativeRelatedLedger
    private let gate: LedgerStoreGate
    private let key: String
    private let spaceID: SpaceID

    public init(
        storeURL: URL, spaceID: SpaceID, storageAllowsSave: Bool = true, ledger: SwiftDataLedgerRepository? = nil
    ) throws {
        linked = .init(store: storeURL, ledger: ledger)
        gate = LedgerStoreGate.forStore(storeURL)
        key = spaceID.rawValue.uuidString
        self.spaceID = spaceID
        let schema = Schema([StoredLifeBook.self])
        let configuration = ModelConfiguration(
            "LifeTools", schema: schema, url: storeURL, allowsSave: storageAllowsSave, cloudKitDatabase: .none)
        let gate = gate
        container = try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            let opened = try ModelContainer(for: schema, configurations: [configuration])
            if storageAllowsSave { try NativeBookDirectory.protectSQLite(at: storeURL) }
            return opened
        }
    }

    public func read() async throws -> NativeLifeBook {
        try linked.withBook(spaceID) { ledger in
            try gate.requireActive(spaceID: spaceID)
            let stored = try load(makeContext()).value
            guard let ledger else { return stored }
            return try stored.resolvingLinks(in: ledger).with(revision: stored.revision)
        }
    }

    public func save(_ book: NativeLifeBook, expectedRevision: Int) async throws -> NativeLifeBook {
        try linked.withBook(spaceID) { ledger in
            try gate.requireActive(spaceID: spaceID)
            try Task.checkCancellation()
            let context = makeContext()
            let current = try load(context)
            guard book.revision == expectedRevision, current.value.revision == expectedRevision else {
                throw DomainValidationError.conflict
            }
            if let ledger, try book.resolvingLinks(in: ledger).with(revision: book.revision) != book {
                throw DomainValidationError.missingReference("related ledger record")
            }
            let accepted = book.with(revision: expectedRevision + 1)
            try accepted.validate()
            let bytes = try Self.encode(accepted)
            if let row = current.row {
                row.contents = bytes
            } else {
                context.insert(StoredLifeBook(id: key, contents: bytes))
            }
            do { try Task.checkCancellation(); try context.save() } catch { context.rollback(); throw error }
            return accepted
        }
    }

    static func install(_ book: NativeLifeBook, storeURL: URL, spaceID: SpaceID) throws {
        let store = try SwiftDataLifeBookStore(storeURL: storeURL, spaceID: spaceID)
        try store.gate.criticalSection.withLock { _ in
            let context = store.makeContext()
            guard try context.fetch(FetchDescriptor<StoredLifeBook>()).isEmpty else {
                throw DomainValidationError.conflict
            }
            let initial = book.with(revision: 0)
            try initial.validate()
            context.insert(StoredLifeBook(id: store.key, contents: try encode(initial)))
            try context.save()
        }
    }

    private static func encode(_ book: NativeLifeBook) throws -> Data {
        let wire = LifeWireBook(book)
        _ = try wire.value()
        return try JSONEncoder().encode(wire)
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
