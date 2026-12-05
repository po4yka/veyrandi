import CryptoKit
import Foundation
public import VeyrandiCore

extension NativeImportCommand {
    public static let partSize = 500

    public static func parts(_ command: LedgerCommand, size: Int = partSize) throws -> [LedgerCommand] {
        guard size > 0 else { throw DomainValidationError.invalidValue("part size") }
        var setup: [LedgerCommandOperation] = []
        var events: [LedgerEvent] = []
        for operation in command.operations {
            if case .event(let event) = operation { events.append(event) } else { setup.append(operation) }
        }
        events.sort {
            ($0.dates.financialDate, $0.id.rawValue.uuidString) < ($1.dates.financialDate, $1.id.rawValue.uuidString)
        }
        let starts = Array(stride(from: 0, to: max(events.count, 1), by: size))
        return try starts.enumerated().map { index, start in
            let operations =
                (index == 0 ? setup : []) + events[start..<min(start + size, events.count)].map { .event($0) }
            let values = [
                command.identity.operationID.uuidString, command.identity.payloadDigest, "part", String(index),
            ]
            let digest = SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
            return try LedgerCommand(
                identity: .init(
                    operationID: NativeImportIdentity.uuid(values), payloadDigest: digest,
                    expectedRevisions: index == 0 ? command.identity.expectedRevisions : []),
                operations: operations, authorDeviceID: command.authorDeviceID, detailedHistory: true)
        }
    }
}
