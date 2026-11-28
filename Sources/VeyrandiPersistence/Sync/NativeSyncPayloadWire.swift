import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeSyncPayloadWire: Codable {
    static let currentFormat = "veyrandi-sync-payload-1"
    let format: String
    let command: LedgerWireCommand
    let units: [LedgerWireUnit]

    static func encode(_ command: LedgerCommand, units: [AccountUnit]) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(
            Self(format: currentFormat, command: .init(command), units: units.map(LedgerWireUnit.init)))
    }

    static func requireConsistentReceipts(
        local: [NativeSyncCommand], held: [NativeSyncCommand], incoming: [NativeSyncCommand]
    ) throws {
        var receipts = Dictionary(uniqueKeysWithValues: local.map { ($0.operationID, $0) })
        for command in held + incoming {
            guard let first = receipts[command.operationID] else {
                receipts[command.operationID] = command
                continue
            }
            guard first.order == command.order, first.committedAt == command.committedAt else {
                throw NativeSyncError.operationConflict
            }
            if first.payload == command.payload { continue }
            let firstCommand: LedgerCommand
            let nextCommand: LedgerCommand
            do {
                firstCommand = try decode(first.payload, known: [])
                nextCommand = try decode(command.payload, known: [])
            } catch {
                throw NativeSyncError.operationConflict
            }
            guard firstCommand == nextCommand else { throw NativeSyncError.operationConflict }
        }
    }

    static func decodeHeld(_ data: Data, known: [AccountUnit]) -> LedgerCommand? {
        do {
            return try decode(data, known: known)
        } catch {
            NativeFailureLog.record("Decode a held sync command", error)
            return nil
        }
    }

    static func decode(_ data: Data, known: [AccountUnit]) throws -> LedgerCommand {
        let wire = try JSONDecoder().decode(Self.self, from: data)
        guard wire.format == currentFormat else { throw NativeSyncError.damaged }
        var lookup: [UUID: AccountUnit] = [:]
        for unit in try wire.units.map({ try $0.value() }) { lookup[unit.id.rawValue] = unit }
        return try resolve(wire.command, fallback: lookup, known: known)
    }

    static func resolve(_ command: LedgerWireCommand, fallback: [UUID: AccountUnit], known: [AccountUnit]) throws
        -> LedgerCommand
    {
        var lookup = fallback
        for unit in known { lookup[unit.id.rawValue] = unit }
        return try command.value(units: lookup)
    }
}
