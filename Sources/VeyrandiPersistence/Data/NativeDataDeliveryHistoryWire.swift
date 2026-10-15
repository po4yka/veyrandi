import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeDataDeliveryHistoryWire: Codable {
    let artifactID: UUID
    let registry: NativeLocalRegistryBasisWire
    let archiveID: UUID
    let capturedAt: Date
    let revision: UInt64
    let facts: [NativeDataWireRead]
    let kind: String
    let bytes: Data
    let state: String
    let attemptID: UUID?
    let unknownAttemptID: UUID?
    init(_ value: NativeDataDeliveryHistory) throws {
        artifactID = value.identity.artifactID; registry = .init(value.identity.registry)
        archiveID = value.identity.archiveID; capturedAt = value.identity.capturedAt
        revision = value.identity.revision.rawValue
        facts = try value.facts.map(NativeDataWireRead.init); kind = value.output.kind.rawValue
        bytes = value.output.bytes
        state = value.lifecycle.state.rawValue; attemptID = value.lifecycle.attemptID
        unknownAttemptID = value.lifecycle.unknownAttemptID
    }
    func value() throws -> NativeDataDeliveryHistory {
        guard let kind = NativeDataDeliveryOutputKind(rawValue: kind),
            let state = NativeDataDeliveryState(rawValue: state)
        else {
            throw LedgerPersistenceError.invalidArchive
        }
        return try .init(
            identity: .init(
                artifactID: artifactID, registry: registry.value(), archiveID: archiveID,
                capturedAt: capturedAt, revision: .init(revision)), facts: facts.map { try $0.value() },
            output: .init(kind: kind, bytes: bytes),
            lifecycle: .init(state: state, attemptID: attemptID, unknownAttemptID: unknownAttemptID))
    }
}
