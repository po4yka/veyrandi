import Foundation
import SwiftData
import Synchronization
import VeyrandiApplication
import VeyrandiCore

enum NativeLocalDataDisk {
    static func read(url: URL, spaceID: SpaceID, owner: LocalIdentity) throws -> FinancialEngineRead {
        let container = try ledgerContainer(url: url)
        let context = ModelContext(container); context.autosaveEnabled = false
        let identity = spaceID.rawValue
        let headers = try context.fetch(
            FetchDescriptor<StoredLocalLedgerIdentity>(predicate: #Predicate { $0.spaceID == identity }))
        let snapshots = try context.fetch(
            FetchDescriptor<StoredLedgerSnapshot>(predicate: #Predicate { $0.spaceID == identity }))
        guard headers.count == 1, snapshots.count <= 1, let header = headers.first else {
            throw LedgerPersistenceError.invalidArchive
        }
        try header.require(owner: owner, space: spaceID)
        let book =
            try snapshots.first.map { try LedgerArchive.decode($0.contents, spaceID: spaceID) }
            ?? LedgerBook(spaceID: spaceID)
        return try .init(ledger: book, basis: header.basis(generation: book.generation))
    }

    static func install(
        book: LedgerBook, descriptor: NativeLocalBook, root: URL, owner: LocalIdentity
    ) throws -> FinancialEngineRead {
        let container = try ledgerContainer(url: descriptor.ledgerURL(in: root))
        let context = ModelContext(container); context.autosaveEnabled = false
        guard try context.fetchCount(FetchDescriptor<StoredLedgerSnapshot>()) == 0,
            try context.fetchCount(FetchDescriptor<StoredLocalLedgerIdentity>()) == 0
        else { throw DomainValidationError.conflict }
        let bytes = try LedgerArchive.encode(book)
        guard try LedgerArchive.decode(bytes, spaceID: descriptor.spaceID) == book else {
            throw LedgerPersistenceError.invalidArchive
        }
        context.insert(StoredLedgerSnapshot(spaceID: descriptor.spaceID.rawValue, contents: bytes))
        context.insert(
            StoredLocalLedgerIdentity(spaceID: descriptor.spaceID, storeID: descriptor.storeID, owner: owner))
        try Task.checkCancellation(); try context.save()
        return try read(url: descriptor.ledgerURL(in: root), spaceID: descriptor.spaceID, owner: owner)
    }

    private static func ledgerContainer(url: URL) throws -> ModelContainer {
        let schema = Schema([StoredLedgerSnapshot.self, StoredLocalLedgerIdentity.self])
        return try ModelContainer(
            for: schema,
            configurations: [ModelConfiguration("LocalLedger", schema: schema, url: url, cloudKitDatabase: .none)])
    }
}
