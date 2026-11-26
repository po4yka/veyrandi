public import Foundation
import SwiftData
import Synchronization
public import VeyrandiApplication
public import VeyrandiCore

@Model
final class StoredPurchaseBook {
    @Attribute(.unique) var id: String
    var contents: Data
    init(id: String, contents: Data) { self.id = id; self.contents = contents }
}

public actor SwiftDataPurchaseDecisionStore: NativePurchaseDecisionStore {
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
        let schema = Schema([StoredPurchaseBook.self])
        let configuration = ModelConfiguration(
            "PurchaseDecisions", schema: schema, url: storeURL, allowsSave: storageAllowsSave, cloudKitDatabase: .none)
        let gate = gate
        container = try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            let opened = try ModelContainer(for: schema, configurations: [configuration])
            if storageAllowsSave { try NativeBookDirectory.protectSQLite(at: storeURL) }
            return opened
        }
    }

    public func read() async throws -> NativePurchaseBook {
        try linked.withBook(spaceID) { ledger in
            try gate.requireActive(spaceID: spaceID)
            let stored = try load(makeContext()).value
            guard let ledger else { return stored }
            return try stored.resolvingLinks(in: ledger).with(revision: stored.revision)
        }
    }

    public func save(_ book: NativePurchaseBook, expectedRevision: Revision) async throws -> NativePurchaseBook {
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
            let accepted = book.with(revision: try current.value.revision.advanced())
            let bytes = try Self.encode(accepted)
            if let row = current.row {
                row.contents = bytes
            } else {
                context.insert(StoredPurchaseBook(id: key, contents: bytes))
            }
            do { try Task.checkCancellation(); try context.save() } catch { context.rollback(); throw error }
            return accepted
        }
    }

    static func install(_ book: NativePurchaseBook, storeURL: URL, spaceID: SpaceID) throws {
        let store = try SwiftDataPurchaseDecisionStore(storeURL: storeURL, spaceID: spaceID)
        try store.gate.criticalSection.withLock { _ in
            let context = store.makeContext()
            guard try context.fetch(FetchDescriptor<StoredPurchaseBook>()).isEmpty else {
                throw DomainValidationError.conflict
            }
            let bytes = try encode(book.with(revision: .initial))
            context.insert(StoredPurchaseBook(id: store.key, contents: bytes))
            try context.save()
        }
    }

    private static func encode(_ book: NativePurchaseBook) throws -> Data {
        let wire = PurchaseWireBook(book)
        _ = try wire.value()
        return try JSONEncoder().encode(wire)
    }

    nonisolated private func makeContext() -> ModelContext {
        let context = ModelContext(container)
        context.autosaveEnabled = false
        return context
    }

    private func load(_ context: ModelContext) throws -> (value: NativePurchaseBook, row: StoredPurchaseBook?) {
        let rows = try context.fetch(FetchDescriptor<StoredPurchaseBook>())
        guard rows.count <= 1 else { throw LedgerPersistenceError.invalidArchive }
        guard let row = rows.first else { return (NativePurchaseBook(), nil) }
        guard row.id == key else { throw LedgerPersistenceError.invalidArchive }
        return (try JSONDecoder().decode(PurchaseWireBook.self, from: row.contents).value(), row)
    }
}
