import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeSourceAccountEvidenceWire: Codable {
    let id: String
    let name: String
    let currencies: [String]
    init(_ value: NativeSourceAccount) {
        id = value.id; name = value.name; currencies = value.currencies.sorted()
    }
    func value() throws -> NativeSourceAccount {
        guard currencies == Array(Set(currencies)).sorted() else {
            throw LedgerPersistenceError.invalidArchive
        }
        return try .init(id: id, name: name, currencies: Set(currencies))
    }
}

/// Sets have a stable array order in the canonical current-format archive.
struct NativeConnectorEvidenceWire: Codable {
    let connectionID: UUID
    let connectorID: String
    let manifestRevision: String
    let recipient: String
    let region: String
    let scopes: [NativeSourceReadScope]
    let generation: UInt64
    let revision: UInt64
    let phase: NativeConnectorPhase
    let historicalExpiry: Date?
    let accounts: [NativeSourceAccountEvidenceWire]
    let bindings: [NativeSourceBinding]
    init(_ value: NativeConnectorEvidence) {
        connectionID = value.connectionID; connectorID = value.connectorID
        manifestRevision = value.manifestRevision; recipient = value.recipient; region = value.region
        scopes = value.scopes.sorted { $0.rawValue < $1.rawValue }
        generation = value.generation; revision = value.revision; phase = value.phase
        historicalExpiry = value.historicalExpiry
        accounts = value.accounts.map(NativeSourceAccountEvidenceWire.init); bindings = value.bindings
    }
    func value() throws -> NativeConnectorEvidence {
        guard scopes == Set(scopes).sorted(by: { $0.rawValue < $1.rawValue }) else {
            throw LedgerPersistenceError.invalidArchive
        }
        return try .init(
            identity: .init(
                connectionID: connectionID,
                manifest: .init(id: connectorID, revision: manifestRevision, recipient: recipient),
                region: region, scopes: Set(scopes)),
            state: .init(generation: generation, revision: revision, phase: phase),
            read: .init(
                historicalExpiry: historicalExpiry, accounts: accounts.map { try $0.value() }, bindings: bindings))
    }
}
