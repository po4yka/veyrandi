public import Foundation
public import VeyrandiCore

public enum NativeLedgerJSON {
    public static func encode(_ read: FinancialEngineRead) throws -> Data {
        try encoder().encode(NativeDataWireRead(read))
    }

    public static func encode(_ command: LedgerCommand) throws -> Data {
        try encoder().encode(LedgerWireCommand(command))
    }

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
