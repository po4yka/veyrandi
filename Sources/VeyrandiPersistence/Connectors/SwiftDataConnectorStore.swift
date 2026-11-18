public import Foundation
import SwiftData
public import VeyrandiApplication
public import VeyrandiCore

@Model
final class StoredNativeConnections {
    @Attribute(.unique) var spaceID: UUID
    var contents: Data
    init(spaceID: UUID, contents: Data) { self.spaceID = spaceID; self.contents = contents }
}

public actor SwiftDataConnectorStore: NativeConnectorStore {
    private let url: URL
    private let ledger: SwiftDataLedgerRepository
    private let spaceID: SpaceID
    private let container: ModelContainer
    private let clock: @Sendable () -> Date
    private let observer: (@Sendable (LedgerCommitStage) throws -> Void)?
    private let receiptLimit: Int
    public init(
        storeURL: URL, ledger: SwiftDataLedgerRepository, spaceID: SpaceID,
        options: NativeConnectorStoreOptions = .init()
    ) throws {
        url = storeURL.standardizedFileURL.resolvingSymlinksInPath(); self.ledger = ledger; self.spaceID = spaceID
        self.observer = options.observer; self.clock = options.clock; receiptLimit = options.receiptLimit
        let schema = Schema([StoredNativeConnections.self])
        let configuration = ModelConfiguration(
            "NativeConnections", schema: schema, url: url,
            allowsSave: options.storageAllowsSave, cloudKitDatabase: .none)
        container = try LedgerStoreGate.withOrderedStores([ledger.storeURL, url]) {
            try LedgerStoreGate.forStore(storeURL).requireActive(spaceID: spaceID)
            _ = try ledger.readLocked(spaceID: spaceID)
            return try ModelContainer(for: schema, configurations: [configuration])
        }
    }
    public func connections(expectedBasis: CalculationReadBasis) async throws -> [NativeConnectorConnection] {
        try checked(expectedBasis) { context in try load(context, basis: expectedBasis).value.connections }
    }
    public func receipts(expectedBasis: CalculationReadBasis) async throws -> [NativeConnectorReceipt] {
        try checked(expectedBasis) { context in try load(context, basis: expectedBasis).value.receipts }
    }
    public func provenance(expectedBasis: CalculationReadBasis) async throws -> NativeConnectorProvenance {
        try checked(expectedBasis) { context in
            let state = try load(context, basis: expectedBasis).value
            let evidence = NativeConnectorProvenance(
                basis: expectedBasis, connections: state.connections.map(NativeConnectorEvidence.init),
                receipts: state.receipts.map(NativeConnectorReceiptEvidence.init))
            try evidence.requireValid(source: ledger.readLocked(spaceID: spaceID))
            return evidence
        }
    }
    public func lookup(operationID: UUID, expectedBasis: CalculationReadBasis) async throws -> NativeConnectorReceipt? {
        try checked(expectedBasis) { context in
            try load(context, basis: expectedBasis).value.receipts.first { $0.original.operationID == operationID }
        }
    }
    public func accept(_ mutation: NativeConnectorMutation) async throws -> NativeConnectorReceipt {
        try checked(mutation.basis) { context in
            let loaded = try load(context, basis: mutation.basis)
            var state = loaded.value
            if let prior = state.receipts.first(where: { $0.original.operationID == mutation.operationID }) {
                guard prior.original == mutation else { throw DomainValidationError.conflict }
                return prior
            }
            let current = try ledger.readLocked(spaceID: spaceID)
            // A grant continues only inside the access revision of its last receipt. After an access change, such
            // as a sync rebuild, the connection stays as evidence and the person starts a new connection.
            if let prior = state.receipts.last(where: { $0.connection.id == mutation.connection.id }) {
                guard prior.original.basis.accessRevision == mutation.basis.accessRevision else {
                    throw DomainValidationError.conflict
                }
            }
            try NativeConnectorAcceptance.validate(
                mutation, connections: state.connections, source: current, at: clock())
            guard mutation.connection.revision < .max else {
                throw DomainValidationError.outOfRange("connection revision")
            }
            let accepted = try mutation.connection.replacing(
                phase: mutation.connection.phase,
                revision: mutation.connection.revision + 1,
                read: .init(
                    grant: mutation.connection.grant,
                    accounts: mutation.connection.accounts, bindings: mutation.connection.bindings))
            let receipt = NativeConnectorReceipt(original: mutation, connection: accepted)
            state.connections.removeAll { $0.id == accepted.id }; state.connections.append(accepted)
            state.connections.sort { $0.id.uuidString < $1.id.uuidString }
            state.receipts.append(receipt)
            state.retainNewestReceipts(limit: receiptLimit)
            guard state.connections.count <= 1024 else { throw DomainValidationError.outOfRange("connections") }
            let bytes = try JSONEncoder().encode(ConnectorWireState(basis: mutation.basis, value: state))
            guard bytes.count <= 16 * 1024 * 1024 else { throw DomainValidationError.outOfRange("connection storage") }
            if let row = loaded.row {
                row.contents = bytes
            } else {
                context.insert(StoredNativeConnections(spaceID: spaceID.rawValue, contents: bytes))
            }
            try save(context, connection: mutation.connection)
            try observer?(.afterSaveBeforeAcknowledgement)
            return receipt
        }
    }
    private func save(_ context: ModelContext, connection: NativeConnectorConnection) throws {
        do {
            try observer?(.beforeSave)
            try requireUnexpired(connection)
            try Task.checkCancellation()
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
    private func checked<Result: Sendable>(
        _ basis: CalculationReadBasis, body: (ModelContext) throws -> Result
    ) throws -> Result {
        try LedgerStoreGate.withOrderedStores([ledger.storeURL, url]) {
            try LedgerStoreGate.forStore(url).requireActive(spaceID: spaceID)
            guard basis.spaceID == spaceID, try ledger.readLocked(spaceID: spaceID).basis == basis else {
                throw DomainValidationError.conflict
            }
            try Task.checkCancellation()
            let context = ModelContext(container); context.autosaveEnabled = false
            return try body(context)
        }
    }
    private func load(_ context: ModelContext, basis: CalculationReadBasis) throws -> (
        row: StoredNativeConnections?, value: ConnectorState
    ) {
        let rows = try context.fetch(FetchDescriptor<StoredNativeConnections>())
        guard rows.count <= 1 else { throw LedgerPersistenceError.invalidArchive }
        guard let row = rows.first else { return (nil, .init(connections: [], receipts: [])) }
        guard row.spaceID == spaceID.rawValue, row.contents.count <= 16 * 1024 * 1024 else {
            throw LedgerPersistenceError.invalidArchive
        }
        let decoded = try JSONDecoder().decode(ConnectorWireState.self, from: row.contents).value(current: basis)
        return (row, decoded)
    }
    private func requireUnexpired(_ connection: NativeConnectorConnection) throws {
        let current = clock()
        guard current.timeIntervalSinceReferenceDate.isFinite else {
            throw DomainValidationError.invalidValue("host clock")
        }
        if let grant = connection.grant, grant.expiresAt <= current { throw DomainValidationError.expired }
    }

}

public struct NativeConnectorStoreOptions: Sendable {
    public let storageAllowsSave: Bool
    public let observer: (@Sendable (LedgerCommitStage) throws -> Void)?
    public let clock: @Sendable () -> Date
    /// Smaller only in a test of the retention rule.
    var receiptLimit = ConnectorState.receiptLimit
    public init(
        storageAllowsSave: Bool = true, observer: (@Sendable (LedgerCommitStage) throws -> Void)? = nil,
        clock: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.storageAllowsSave = storageAllowsSave; self.observer = observer; self.clock = clock
    }
}
