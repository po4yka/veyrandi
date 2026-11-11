public import Foundation
public import VeyrandiCore

public enum NativeLocalBookLocation: Hashable, Sendable {
    case current(ledgerFilename: String)
    case restored(directoryID: UUID)
}

public struct NativeLocalBook: Hashable, Sendable {
    public let spaceID: SpaceID
    public let storeID: UUID
    public let name: String
    public let location: NativeLocalBookLocation

    public init(spaceID: SpaceID, storeID: UUID, name: String, location: NativeLocalBookLocation) throws {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, name.count <= 120 else { throw DomainValidationError.invalidValue("local book name") }
        if case .current(let filename) = location {
            guard filename == URL(fileURLWithPath: filename).lastPathComponent,
                !filename.hasPrefix("."), filename.hasSuffix(".sqlite"), !filename.contains("/")
            else { throw DomainValidationError.invalidValue("local ledger filename") }
        }
        self.spaceID = spaceID
        self.storeID = storeID
        self.name = name
        self.location = location
    }

    public func directoryURL(in root: URL) -> URL {
        switch location {
        case .current: root
        case .restored(let identity): root.appending(path: "books/\(identity.uuidString)", directoryHint: .isDirectory)
        }
    }

    public func ledgerURL(in root: URL) -> URL {
        switch location {
        case .current(let filename): root.appending(path: filename)
        case .restored: directoryURL(in: root).appending(path: NativeLocalBookStore.ledger.rawValue)
        }
    }

    public func storeURL(_ store: NativeLocalBookStore, in root: URL) -> URL {
        store == .ledger ? ledgerURL(in: root) : directoryURL(in: root).appending(path: store.rawValue)
    }
}

/// The one list of per-book store files. Book deletion and restore staging read it, so neither can miss a store.
public enum NativeLocalBookStore: String, CaseIterable, Sendable {
    case ledger = "ledger.sqlite"
    case reviews = "ledger-reviews.sqlite"
    case discardedIntents = "discarded-intents.sqlite"
    case entryDrafts = "basis-entry-drafts.sqlite"
    case planningDrafts = "planning-drafts.sqlite"
    case analysisHistory = "analysis-history.sqlite"
    case connections = "connections.sqlite"
    case overview = "overview.sqlite"
    case purchases = "purchase-decisions.sqlite"
    /// Shopping lists, weekend windows, businesses, and plans.
    case life = "life-tools.sqlite"
    /// Photos and documents of records.
    case attachments = "attachments.sqlite"

    /// Restore writes only these stores. The other stores of a restored book start empty.
    public static let restored: [Self] = [.ledger, .overview, .purchases, .life, .attachments]
    public static let importedSourcesFilename = "imported-sources.json"

    /// A SQLite store keeps its write-ahead log and shared memory beside the main file.
    public static func files(of store: URL) -> [URL] {
        [store, URL(fileURLWithPath: store.path + "-wal"), URL(fileURLWithPath: store.path + "-shm")]
    }
}

public struct NativeLocalRegistryBasis: Hashable, Sendable {
    public let storeID: UUID
    public let principal: EntityID<LocalIdentity>
    public let revision: Revision
    public init(storeID: UUID, principal: EntityID<LocalIdentity>, revision: Revision) {
        self.storeID = storeID
        self.principal = principal
        self.revision = revision
    }
}

public struct NativeLocalRegistryRead: Hashable, Sendable {
    public let basis: NativeLocalRegistryBasis
    public let books: [NativeLocalBook]
    public let selectedSpaceID: SpaceID?
    public init(basis: NativeLocalRegistryBasis, books: [NativeLocalBook], selectedSpaceID: SpaceID?) throws {
        let validSelection = books.isEmpty ? selectedSpaceID == nil : books.contains { $0.spaceID == selectedSpaceID }
        guard Set(books.map(\.spaceID)).count == books.count,
            Set(books.map(\.storeID)).count == books.count,
            validSelection
        else { throw DomainValidationError.invalidValue("local registry books") }
        self.basis = basis
        self.books = books
        self.selectedSpaceID = selectedSpaceID
    }
}

public struct NativeLocalRestoreDestination: Hashable, Sendable {
    public let sourceSpaceID: SpaceID
    public let book: NativeLocalBook
    public init(sourceSpaceID: SpaceID, book: NativeLocalBook) {
        self.sourceSpaceID = sourceSpaceID
        self.book = book
    }
}

/// The whole backup command is separate from financial execution. Imported inputs never enter active queues.
public struct NativeReviewedLocalRestore: Hashable, Sendable {
    public let operationID: UUID
    public let archive: NativeDataArchive
    public let registry: NativeLocalRegistryRead
    public let authority: NativeLocalRestoreAuthority
    public let destinations: [NativeLocalRestoreDestination]

    public init(
        operationID: UUID, archive: NativeDataArchive, registry: NativeLocalRegistryRead,
        authority: NativeLocalRestoreAuthority, destinations: [NativeLocalRestoreDestination]
    ) throws {
        let archiveSpaces = archive.books.map { $0.source.basis.spaceID }
        try authority.require(registry: registry)
        guard destinations.map(\.sourceSpaceID) == archiveSpaces,
            Set(destinations.map { $0.book.spaceID }).count == destinations.count,
            Set(destinations.map { $0.book.storeID }).count == destinations.count
        else { throw DomainValidationError.scopeMismatch }
        var directories: Set<UUID> = []
        let occupied = Set(registry.books.map(\.spaceID) + archive.books.map { $0.source.basis.spaceID })
        for destination in destinations {
            guard case .restored(let identity) = destination.book.location,
                directories.insert(identity).inserted, !occupied.contains(destination.book.spaceID)
            else { throw DomainValidationError.scopeMismatch }
            let source = archive.books.first { $0.source.basis.spaceID == destination.sourceSpaceID }
            guard let source,
                !source.source.ledger.execution.importedReceipts.contains(where: {
                    $0.source.result.metadata.spaceID == destination.book.spaceID
                })
            else { throw DomainValidationError.scopeMismatch }
        }
        self.operationID = operationID
        self.archive = archive
        self.registry = registry
        self.authority = authority
        self.destinations = destinations
    }

    public static func prepare(
        archive: NativeDataArchive, registry: NativeLocalRegistryRead, authority: NativeLocalRestoreAuthority,
        names: [String], operationID: UUID = UUID()
    ) throws -> Self {
        guard names.count == archive.books.count else { throw DomainValidationError.invalidValue("restore names") }
        let destinations = try zip(archive.books, names).map { snapshot, name in
            NativeLocalRestoreDestination(
                sourceSpaceID: snapshot.source.basis.spaceID,
                book: try .init(
                    spaceID: SpaceID(), storeID: UUID(), name: name, location: .restored(directoryID: UUID())))
        }
        return try .init(
            operationID: operationID, archive: archive, registry: registry, authority: authority,
            destinations: destinations)
    }
}

public struct NativeLocalRestoreAcceptance: Hashable, Sendable {
    public let receipt: NativeLocalRestoreReceipt
    public let registry: NativeLocalRegistryRead
    public init(receipt: NativeLocalRestoreReceipt, registry: NativeLocalRegistryRead) {
        self.receipt = receipt
        self.registry = registry
    }
}

public protocol NativeLocalDataRegistry: Sendable {
    func read() async throws -> NativeLocalRegistryRead
    func restore(_ review: NativeReviewedLocalRestore, at instant: Date) async throws -> NativeLocalRestoreAcceptance
    func lookup(operationID: UUID) async throws -> NativeLocalRestoreLookup?
    func importedSources(spaceID: SpaceID) async throws -> [NativeDataOriginalSource]
    func prepareSelection(spaceID: SpaceID, source: CalculationReadBasis) async throws
        -> NativeReviewedLocalBookSelection
    func select(_ review: NativeReviewedLocalBookSelection, at instant: Date) async throws
        -> NativeLocalBookSelectionAcceptance
    func selectionReceipt(operationID: UUID) async throws -> NativeLocalBookSelectionReceipt?
    func prepareDeletion(source: CalculationReadBasis, replacementSpaceID: SpaceID?) async throws
        -> NativeReviewedLocalBookDeletion
    func delete(_ review: NativeReviewedLocalBookDeletion, at instant: Date) async throws
        -> NativeLocalBookDeletionAcceptance
    func deletionReceipt(operationID: UUID) async throws -> NativeLocalBookDeletionReceipt?
    func prepareCreation(name: String) async throws -> NativeReviewedLocalBookCreation
    func create(_ review: NativeReviewedLocalBookCreation, at instant: Date) async throws
        -> NativeLocalBookCreationAcceptance
    func creationReceipt(operationID: UUID) async throws -> NativeLocalBookCreationLookup?
    /// Gives a local space other than Personal a new name. The identity, the store and the selection stay.
    func rename(spaceID: SpaceID, to name: String, from registry: NativeLocalRegistryRead) async throws
        -> NativeLocalRegistryRead
}

public extension NativeLocalDataRegistry {
    func rename(spaceID: SpaceID, to name: String, from registry: NativeLocalRegistryRead) async throws
        -> NativeLocalRegistryRead
    { throw DomainValidationError.scopeMismatch }
}
