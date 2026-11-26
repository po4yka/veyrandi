import Foundation
import SwiftData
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
            FetchDescriptor<StoredLedgerHead>(predicate: #Predicate { $0.spaceID == identity }))
        guard headers.count == 1, snapshots.count <= 1, let header = headers.first else {
            throw LedgerPersistenceError.invalidArchive
        }
        try header.require(owner: owner, space: spaceID)
        let book =
            try snapshots.first.map { header in
                try LedgerPreparedTransfer.resolve(
                    LedgerRows.read(header, in: context), header: header,
                    context: context, storeURL: url, canMaterialize: false)
            }
            ?? LedgerRows.emptyBook(spaceID, in: context)
        return try .init(ledger: book, basis: header.basis(generation: book.generation))
    }

    static func install(
        restoration: LedgerRestoredBook, descriptor: NativeLocalBook, root: URL, owner: LocalIdentity
    ) throws -> FinancialEngineRead {
        let snapshot = try LedgerSyncSnapshot.encode(restoration.book, orders: [:], restoration: UUID())
        return try install(book: restoration.book, descriptor: descriptor, root: root, owner: owner, snapshot: snapshot)
    }

    static func install(
        book: LedgerBook, descriptor: NativeLocalBook, root: URL, owner: LocalIdentity
    ) throws -> FinancialEngineRead {
        try install(book: book, descriptor: descriptor, root: root, owner: owner, snapshot: nil)
    }

    private static func install(
        book: LedgerBook, descriptor: NativeLocalBook, root: URL, owner: LocalIdentity, snapshot: Data?
    ) throws -> FinancialEngineRead {
        let container = try ledgerContainer(url: descriptor.ledgerURL(in: root))
        let context = ModelContext(container); context.autosaveEnabled = false
        guard try context.fetchCount(FetchDescriptor<StoredLedgerHead>()) == 0,
            try context.fetchCount(FetchDescriptor<StoredLedgerRecord>()) == 0,
            try context.fetchCount(FetchDescriptor<StoredLocalLedgerIdentity>()) == 0
        else { throw DomainValidationError.conflict }
        guard book.spaceID == descriptor.spaceID else { throw DomainValidationError.scopeMismatch }
        let header = StoredLedgerHead(spaceID: descriptor.spaceID.rawValue)
        header.syncSnapshot = snapshot
        context.insert(header)
        try LedgerRows.write(book, replacing: LedgerBook(spaceID: book.spaceID), header: header, in: context)
        header.newestOrder = UInt64(book.journal.count)
        context.insert(
            StoredLocalLedgerIdentity(spaceID: descriptor.spaceID, storeID: descriptor.storeID, owner: owner))
        try Task.checkCancellation(); try context.save()
        return try read(url: descriptor.ledgerURL(in: root), spaceID: descriptor.spaceID, owner: owner)
    }

    private static func ledgerContainer(url: URL) throws -> ModelContainer {
        let schema = LedgerRows.schema
        return try ModelContainer(
            for: schema,
            configurations: [ModelConfiguration("LocalLedger", schema: schema, url: url, cloudKitDatabase: .none)])
    }
}
