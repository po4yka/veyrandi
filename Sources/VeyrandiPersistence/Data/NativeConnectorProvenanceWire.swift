import Foundation
import VeyrandiApplication
import VeyrandiCore

/// Current-format evidence coding never reconstructs a read grant or callback.
struct NativeConnectorReceiptEvidenceWire: Codable {
    let operationID: UUID
    let basis: LedgerWireCalculationBasis
    let expectedRevision: UInt64?
    let reviewed: NativeConnectorEvidenceWire
    let accepted: NativeConnectorEvidenceWire
    init(_ value: NativeConnectorReceiptEvidence) {
        operationID = value.operationID; basis = .init(value.basis)
        expectedRevision = value.expectedRevision; reviewed = .init(value.reviewed); accepted = .init(value.accepted)
    }
    func value() throws -> NativeConnectorReceiptEvidence {
        try .init(
            operationID: operationID, basis: basis.value(), expectedRevision: expectedRevision,
            reviewed: reviewed.value(), accepted: accepted.value())
    }
}

struct NativeConnectorProvenanceWire: Codable {
    let basis: LedgerWireCalculationBasis
    let connections: [NativeConnectorEvidenceWire]
    let receipts: [NativeConnectorReceiptEvidenceWire]
    init(_ value: NativeConnectorProvenance) {
        basis = .init(value.basis); connections = value.connections.map(NativeConnectorEvidenceWire.init)
        receipts = value.receipts.map(NativeConnectorReceiptEvidenceWire.init)
    }
    func value() throws -> NativeConnectorProvenance {
        try .init(
            basis: basis.value(), connections: connections.map { try $0.value() },
            receipts: receipts.map { try $0.value() })
    }
}
