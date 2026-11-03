import Foundation
import VeyrandiApplication
import VeyrandiCore

/// One command with the account units that it may reference, so another device can decode it before it has applied
/// the commands that created those units. Units already in the receiving book take precedence.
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

    static func decode(_ data: Data, known: [AccountUnit]) throws -> LedgerCommand {
        let wire = try JSONDecoder().decode(Self.self, from: data)
        guard wire.format == currentFormat else { throw NativeSyncError.damaged }
        var lookup: [UUID: AccountUnit] = [:]
        for unit in try wire.units.map({ try $0.value() }) { lookup[unit.id.rawValue] = unit }
        for unit in known { lookup[unit.id.rawValue] = unit }
        return try wire.command.value(units: lookup)
    }
}
