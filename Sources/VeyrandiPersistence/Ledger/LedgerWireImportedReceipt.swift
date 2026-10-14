import Foundation
import VeyrandiCore

struct LedgerWireImportedReceipt: Codable {
    struct Binding: Codable {
        let source: LedgerWireEntityReference
        let destination: LedgerWireEntityReference
        init(_ value: LedgerImportedTargetBinding) {
            source = .init(value.source)
            destination = .init(value.destination)
        }
        func value() -> LedgerImportedTargetBinding {
            .init(source: source.value(), destination: destination.value())
        }
    }
    let source: LedgerWireJournal
    let sourceUnits: [LedgerWireUnit]
    let destinationResult: LedgerWireReference
    let bindings: [Binding]

    init(_ value: ImportedLedgerReceipt) throws {
        source = try .init(value.source)
        sourceUnits = value.sourceUnits.map(LedgerWireUnit.init)
        destinationResult = .init(value.destinationResult)
        bindings = value.targetBindings.map(Binding.init)
    }
    func value() throws -> ImportedLedgerReceipt {
        let units = try sourceUnits.map { try $0.value() }
        guard Set(units.map(\.id)).count == units.count else { throw LedgerPersistenceError.invalidArchive }
        let lookup = Dictionary(uniqueKeysWithValues: units.map { ($0.id.rawValue, $0) })
        return try .init(
            source: source.value(units: lookup), sourceUnits: units,
            destinationResult: destinationResult.value(), targetBindings: bindings.map { $0.value() })
    }
}
