import Foundation
import VeyrandiApplication
import VeyrandiCore

struct ConnectorState: Sendable {
    /// The store keeps this number of receipts for one book.
    static let receiptLimit = 4096
    var connections: [NativeConnectorConnection]
    var receipts: [NativeConnectorReceipt]

    /// Keeps the newest `limit` receipts. The receipt of the current state of each connection always stays, so
    /// each connection keeps its evidence; a book has fewer connections than the limit.
    mutating func retainNewestReceipts(limit: Int) {
        var excess = receipts.count - limit
        guard excess > 0 else { return }
        receipts = receipts.filter { receipt in
            guard excess > 0, !connections.contains(receipt.connection) else { return true }
            excess -= 1
            return false
        }
    }
}
struct ConnectorWireMutation: Codable {
    let operation: UUID
    let basis: LedgerWireCalculationBasis
    let expectedRevision: UInt64?
    let connection: NativeConnectorConnection
    init(_ value: NativeConnectorMutation) {
        operation = value.operationID; basis = .init(value.basis); expectedRevision = value.expectedRevision
        connection = value.connection
    }
    func value() throws -> NativeConnectorMutation {
        try connection.requireValid()
        return try .init(
            operationID: operation, basis: basis.value(), expectedRevision: expectedRevision, connection: connection)
    }
}
struct ConnectorWireReceipt: Codable {
    let original: ConnectorWireMutation
    let connection: NativeConnectorConnection
    init(_ value: NativeConnectorReceipt) { original = .init(value.original); connection = value.connection }
    func value() throws -> NativeConnectorReceipt {
        try connection.requireValid()
        let original = try original.value()
        guard original.connection.revision < .max else { throw LedgerPersistenceError.invalidArchive }
        let expected = try original.connection.replacing(
            phase: original.connection.phase,
            revision: original.connection.revision + 1,
            read: .init(
                grant: original.connection.grant,
                accounts: original.connection.accounts, bindings: original.connection.bindings))
        guard expected == connection else { throw LedgerPersistenceError.invalidArchive }
        return .init(original: original, connection: connection)
    }
}
struct ConnectorWireState: Codable {
    let format: String
    let basis: LedgerWireCalculationBasis
    let connections: [NativeConnectorConnection]
    let receipts: [ConnectorWireReceipt]
    init(basis: CalculationReadBasis, value: ConnectorState) {
        format = "native-connector-state"; self.basis = .init(basis); connections = value.connections
        receipts = value.receipts.map(ConnectorWireReceipt.init)
    }
    func value(current: CalculationReadBasis) throws -> ConnectorState {
        let stored = try basis.value()
        // A sync rebuild raises the access generation of the book. The connections and receipts of an earlier
        // access generation stay readable as evidence; the store refuses to continue them (see `accept`).
        guard format == "native-connector-state", stored.isSameStoreNotNewer(than: current),
            connections.count <= 1024, receipts.count <= ConnectorState.receiptLimit,
            Set(connections.map(\.id)).count == connections.count
        else { throw LedgerPersistenceError.invalidArchive }
        for connection in connections { try connection.requireValid() }
        let decoded = try receipts.map { try $0.value() }
        guard Set(decoded.map { $0.original.operationID }).count == decoded.count,
            decoded.allSatisfy({ $0.original.basis.isSameStoreNotNewer(than: current) }),
            connections.allSatisfy({ connection in decoded.contains { $0.connection == connection } })
        else { throw LedgerPersistenceError.invalidArchive }
        return .init(connections: connections, receipts: decoded)
    }
}
