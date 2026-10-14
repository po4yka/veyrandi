import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeCancelledLedgerCommandWire: Codable {
    let kind: String
    let operationID: UUID
    let payloadDigest: String
    let basis: LedgerWireCalculationBasis
    let cancelledAt: Date
    init(_ value: NativeCancelledLedgerCommand) {
        kind = "native-local-review-discard"; operationID = value.operationID; payloadDigest = value.payloadDigest
        basis = .init(value.basis); cancelledAt = value.cancelledAt
    }
    func value() throws -> NativeCancelledLedgerCommand {
        guard kind == "native-local-review-discard" else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            operationID: operationID, payloadDigest: payloadDigest, basis: basis.value(), cancelledAt: cancelledAt)
    }
}
