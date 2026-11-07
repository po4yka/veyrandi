public import Foundation
public import VeyrandiCore

/// The current-format JSON of a read and a command for host tools. Decoding grants no write access.
public enum NativeLedgerJSON {
    public static func encode(_ read: FinancialEngineRead) throws -> Data {
        try encoder().encode(NativeDataWireRead(read))
    }

    public static func encode(_ command: LedgerCommand) throws -> Data {
        try encoder().encode(LedgerWireCommand(command))
    }

    /// Units that the command itself declares resolve its openings and events, as in a retained review.
    public static func decodeCommand(_ bytes: Data, units: [AccountUnit]) throws -> LedgerCommand {
        let wire = try JSONDecoder().decode(LedgerWireCommand.self, from: bytes)
        var lookup = Dictionary(uniqueKeysWithValues: units.map { ($0.id.rawValue, $0) })
        for case .unit(let unit) in wire.operations {
            let value = try unit.value()
            lookup[value.id.rawValue] = value
        }
        return try wire.value(units: lookup)
    }

    private static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .prettyPrinted]
        return encoder
    }
}
