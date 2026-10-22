import CryptoKit
import Foundation
import VeyrandiCore

struct NativeCatalogCommandContext {
    let read: FinancialEngineRead
    let deviceID: UUID
    let instant: Date
    let operationID: UUID

    func command(
        _ operation: LedgerCommandOperation, fields: [String], expected: [ExpectedLedgerRevision]
    ) throws -> LedgerCommand {
        let payload =
            fields + [
                read.ledger.spaceID.rawValue.uuidString, read.basis.storeID.uuidString,
                read.basis.principal.rawValue.uuidString, String(read.ledger.generation.rawValue),
                deviceID.uuidString, String(instant.timeIntervalSinceReferenceDate),
            ]
        let digest = SHA256.hash(data: try JSONEncoder().encode(payload)).map { String(format: "%02x", $0) }.joined()
        let command = try LedgerCommand(
            identity: .init(operationID: operationID, payloadDigest: digest, expectedRevisions: expected),
            operations: [operation], authorDeviceID: deviceID, detailedHistory: true)
        _ = try read.ledger.applying(command, at: instant)
        return command
    }

    static func revision(
        _ target: LedgerEntityReference, _ proposed: RecordMetadata, _ old: RecordMetadata?
    ) throws -> [ExpectedLedgerRevision] {
        guard old == nil || old?.revision == proposed.revision else { throw DomainValidationError.conflict }
        return old.map { [.init(target: target, revision: $0.revision)] } ?? []
    }

    static func fields(_ metadata: RecordMetadata) throws -> [String] {
        guard metadata.state.hasFinancialEffect else {
            throw DomainValidationError.invalidState("archive catalog item instead")
        }
        return [
            metadata.spaceID.rawValue.uuidString, String(metadata.revision.rawValue),
            String(metadata.createdAt.timeIntervalSinceReferenceDate),
            String(metadata.updatedAt.timeIntervalSinceReferenceDate),
            metadata.state.isActive ? "active" : "archived",
        ]
    }

    static func requireName(_ name: String, others: [String]) throws {
        guard DomainText.label(name, maximumLength: 80) == name else {
            throw DomainValidationError.invalidValue("catalog name")
        }
        guard
            !others.contains(where: {
                $0.compare(name, options: [.caseInsensitive], locale: .init(identifier: "en_US_POSIX")) == .orderedSame
            })
        else { throw DomainValidationError.conflict }
    }
}
