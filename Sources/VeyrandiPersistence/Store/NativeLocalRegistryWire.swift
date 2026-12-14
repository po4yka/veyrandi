import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeLocalBookWire: Codable {
    let spaceID: UUID
    let storeID: UUID
    let name: String
    let location: String
    let filename: String?
    let directoryID: UUID?
    init(_ value: NativeLocalBook) {
        spaceID = value.spaceID.rawValue; storeID = value.storeID; name = value.name
        switch value.location {
        case .current(let file): location = "current"; filename = file; directoryID = nil
        case .restored(let identity): location = "restored"; filename = nil; directoryID = identity
        }
    }
    func value() throws -> NativeLocalBook {
        let decoded: NativeLocalBookLocation
        switch (location, filename, directoryID) {
        case ("current", .some(let file), nil): decoded = .current(ledgerFilename: file)
        case ("restored", nil, .some(let identity)): decoded = .restored(directoryID: identity)
        default: throw LedgerPersistenceError.invalidArchive
        }
        return try .init(spaceID: .init(spaceID), storeID: storeID, name: name, location: decoded)
    }
}

struct NativeLocalRegistryReadWire: Codable {
    let storeID: UUID
    let principal: UUID
    let revision: UInt64
    let books: [NativeLocalBookWire]
    let selectedSpaceID: UUID?
    init(_ value: NativeLocalRegistryRead) {
        storeID = value.basis.storeID; principal = value.basis.principal.rawValue
        revision = value.basis.revision.rawValue; books = value.books.map(NativeLocalBookWire.init)
        selectedSpaceID = value.selectedSpaceID?.rawValue
    }
    func value() throws -> NativeLocalRegistryRead {
        try .init(
            basis: .init(storeID: storeID, principal: .init(principal), revision: .init(revision)),
            books: books.map { try $0.value() }, selectedSpaceID: selectedSpaceID.map(SpaceID.init))
    }
}

struct NativeLocalDestinationWire: Codable {
    let sourceSpaceID: UUID
    let book: NativeLocalBookWire
    init(_ value: NativeLocalRestoreDestination) {
        sourceSpaceID = value.sourceSpaceID.rawValue; book = .init(value.book)
    }
    func value() throws -> NativeLocalRestoreDestination {
        try .init(sourceSpaceID: .init(sourceSpaceID), book: book.value())
    }
}

struct NativeLocalRegistryContents {
    var read: NativeLocalRegistryRead
    var receipts: [NativeLocalRestoreReceipt]
    var selections: [NativeLocalBookSelectionReceipt]
    var retiredRestores: [NativeLocalRestoreTombstone]
    var deletions: [NativeLocalDeletionState]
    var creations: [NativeLocalBookCreationReceipt]
    var retiredCreations: [NativeLocalBookCreationTombstone]

    func requireUnusedOperation(_ identity: UUID) throws {
        let identities =
            receipts.map(\.operationID) + selections.map(\.operationID)
            + retiredRestores.map(\.operationID) + deletions.map { $0.receipt.operationID }
            + creations.map(\.operationID) + retiredCreations.map(\.operationID)
        guard !identities.contains(identity) else { throw DomainValidationError.conflict }
    }
}

struct NativeLocalRegistryWire: Codable {
    let format: String
    let read: NativeLocalRegistryReadWire
    let receipts: [NativeLocalRestoreReceiptWire]
    let selections: [NativeLocalSelectionReceiptWire]
    let retiredRestores: [NativeLocalRestoreTombstoneWire]
    let deletions: [NativeLocalDeletionWire]
    let creations: [NativeLocalCreationReceiptWire]
    let retiredCreations: [NativeLocalCreationTombstoneWire]
    init(_ value: NativeLocalRegistryContents) throws {
        format = "veyrandi-native-local-registry"
        read = .init(value.read); receipts = value.receipts.map(NativeLocalRestoreReceiptWire.init)
        selections = value.selections.map(NativeLocalSelectionReceiptWire.init)
        retiredRestores = value.retiredRestores.map(NativeLocalRestoreTombstoneWire.init)
        deletions = value.deletions.map(NativeLocalDeletionWire.init)
        creations = value.creations.map(NativeLocalCreationReceiptWire.init)
        retiredCreations = value.retiredCreations.map(NativeLocalCreationTombstoneWire.init)
    }
    func value() throws -> NativeLocalRegistryContents {
        guard format == "veyrandi-native-local-registry" else { throw LedgerPersistenceError.invalidArchive }
        let decoded = try receipts.map { try $0.value() }
        let selected = try selections.map { try $0.value() }
        let retired = try retiredRestores.map { try $0.value() }
        let deleted = try deletions.map { try $0.value() }
        let created = try creations.map { try $0.value() }
        let retiredCreated = try retiredCreations.map { try $0.value() }
        let operations =
            decoded.map(\.operationID) + selected.map(\.operationID)
            + retired.map(\.operationID) + deleted.map { $0.receipt.operationID }
            + created.map(\.operationID) + retiredCreated.map(\.operationID)
        let snapshot = try read.value()
        guard Set(operations).count == operations.count,
            deleted.allSatisfy({ $0.acceptedRevision <= snapshot.basis.revision })
        else {
            throw LedgerPersistenceError.invalidArchive
        }
        return .init(
            read: snapshot, receipts: decoded, selections: selected, retiredRestores: retired, deletions: deleted,
            creations: created, retiredCreations: retiredCreated)
    }
}
