import Foundation
import VeyrandiApplication
import VeyrandiCore

struct ConnectorState: Sendable {
    var connections: [NativeConnectorConnection]
    var receipts: [NativeConnectorReceipt]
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
        guard format == "native-connector-state", stored.spaceID == current.spaceID,
            stored.principal == current.principal, stored.storeID == current.storeID,
            stored.accessRevision == current.accessRevision, stored.storeGeneration <= current.storeGeneration,
            connections.count <= 1024, receipts.count <= 4096,
            Set(connections.map(\.id)).count == connections.count
        else { throw LedgerPersistenceError.invalidArchive }
        for connection in connections { try connection.requireValid() }
        let decoded = try receipts.map { try $0.value() }
        guard Set(decoded.map { $0.original.operationID }).count == decoded.count,
            decoded.allSatisfy({ receipt in
                let original = receipt.original.basis
                return original.spaceID == current.spaceID && original.principal == current.principal
                    && original.storeID == current.storeID && original.accessRevision == current.accessRevision
                    && original.storeGeneration <= current.storeGeneration
            }), connections.allSatisfy({ connection in decoded.contains { $0.connection == connection } })
        else { throw LedgerPersistenceError.invalidArchive }
        return .init(connections: connections, receipts: decoded)
    }
}
