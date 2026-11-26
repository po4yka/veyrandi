public import Foundation
import SwiftData
import Synchronization
public import VeyrandiApplication
public import VeyrandiCore

@Model
final class StoredOverviewState {
    @Attribute(.unique) var id: String
    var contents: Data
    init(id: String, contents: Data) { self.id = id; self.contents = contents }
}

public actor SwiftDataOverviewStore: NativeOverviewStore {
    private var container: ModelContainer?
    private let linked: NativeRelatedLedger
    private let gate: LedgerStoreGate
    private let storeURL: URL
    private let storageAllowsSave: Bool

    public init(storeURL: URL, storageAllowsSave: Bool = true, ledger: SwiftDataLedgerRepository? = nil) throws {
        linked = .init(store: storeURL, ledger: ledger)
        gate = LedgerStoreGate.forStore(storeURL)
        self.storeURL = storeURL; self.storageAllowsSave = storageAllowsSave
    }

    public func read(scope: NativeOverviewScope) async throws -> NativeOverviewState {
        try linked.withBook(scope.spaceID) { ledger in
            try gate.requireActive(spaceID: scope.spaceID)
            let stored = try Self.load(scope: scope, context: makeContext()).value
            guard let ledger else { return stored }
            return try stored.resolvingLinks(in: ledger, owner: scope.ownerID).replacing(revision: stored.revision)
        }
    }

    public func save(_ value: NativeOverviewState, expectedRevision: Revision) async throws -> NativeOverviewState {
        try linked.withBook(value.scope.spaceID) { ledger in
            try gate.requireActive(spaceID: value.scope.spaceID)
            try Task.checkCancellation()
            let context = try makeContext()
            let current = try Self.load(scope: value.scope, context: context)
            guard value.revision == expectedRevision, current.value.revision == expectedRevision else {
                throw DomainValidationError.conflict
            }
            if let ledger {
                let valid = try value.resolvingLinks(in: ledger, owner: value.scope.ownerID).replacing(
                    revision: value.revision)
                guard valid == value else { throw DomainValidationError.missingReference("related ledger record") }
            }
            let accepted = try value.replacing(revision: expectedRevision.advanced())
            try Self.write(accepted, row: current.row, context: context)
            return accepted
        }
    }

    static func install(_ value: NativeOverviewState, storeURL: URL) throws {
        let gate = LedgerStoreGate.forStore(storeURL)
        try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: value.scope.spaceID)
            let container = try Self.container(url: storeURL, allowsSave: true)
            let context = ModelContext(container); context.autosaveEnabled = false
            let existing = try load(scope: value.scope, context: context)
            guard existing.row == nil else { throw DomainValidationError.conflict }
            try write(value, row: nil, context: context)
        }
    }

    private static func container(url: URL, allowsSave: Bool) throws -> ModelContainer {
        let schema = Schema([StoredOverviewState.self])
        let configuration = ModelConfiguration(
            "Overview", schema: schema, url: url, allowsSave: allowsSave, cloudKitDatabase: .none)
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    private func makeContext() throws -> ModelContext {
        let opened: ModelContainer
        if let container {
            opened = container
        } else {
            opened = try Self.container(url: storeURL, allowsSave: storageAllowsSave)
            container = opened
        }
        let context = ModelContext(opened); context.autosaveEnabled = false; return context
    }

    private static func key(_ scope: NativeOverviewScope) -> String {
        scope.ownerID.rawValue.uuidString + ":" + scope.spaceID.rawValue.uuidString
    }

    private static func load(scope: NativeOverviewScope, context: ModelContext) throws -> (
        value: NativeOverviewState, row: StoredOverviewState?
    ) {
        let id = key(scope)
        var descriptor = FetchDescriptor<StoredOverviewState>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 2
        let rows = try context.fetch(descriptor)
        guard rows.count <= 1 else { throw LedgerPersistenceError.invalidArchive }
        guard let row = rows.first else { return (try .init(scope: scope), nil) }
        guard row.contents.count <= 8 * 1024 * 1024 else { throw LedgerPersistenceError.invalidArchive }
        let wire = try JSONDecoder().decode(NativeOverviewWireState.self, from: row.contents)
        let value = try wire.value()
        guard value.scope == scope else { throw LedgerPersistenceError.invalidArchive }
        return (value, row)
    }

    private static func write(_ value: NativeOverviewState, row: StoredOverviewState?, context: ModelContext) throws {
        let wire = NativeOverviewWireState(value)
        guard try wire.value() == value else { throw LedgerPersistenceError.invalidArchive }
        let bytes = try JSONEncoder().encode(wire)
        guard bytes.count <= 8 * 1024 * 1024 else { throw LedgerPersistenceError.invalidArchive }
        if let row {
            row.contents = bytes
        } else {
            context.insert(StoredOverviewState(id: key(value.scope), contents: bytes))
        }
        do { try Task.checkCancellation(); try context.save() } catch { context.rollback(); throw error }
    }
}
