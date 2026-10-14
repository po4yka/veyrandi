import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeLedgerReviewWire: Codable {
    let format: Int
    let command: LedgerWireCommand
    let basis: LedgerWireCalculationBasis
    let units: [LedgerWireUnit]
    let preparedAt: Date

    init(_ value: NativeReviewedLedgerCommand) {
        format = 1
        command = .init(value.command)
        basis = .init(value.basis)
        units = value.units.map(LedgerWireUnit.init)
        preparedAt = value.preparedAt
    }

    func value() throws -> NativeReviewedLedgerCommand {
        guard format == 1 else { throw LedgerPersistenceError.invalidArchive }
        let decoded = try units.map { try $0.value() }
        guard Set(decoded.map(\.id)).count == decoded.count else { throw LedgerPersistenceError.invalidArchive }
        let lookup = Dictionary(uniqueKeysWithValues: decoded.map { ($0.id.rawValue, $0) })
        return try .init(
            command: command.value(units: lookup), basis: basis.value(), units: decoded, preparedAt: preparedAt)
    }
}
