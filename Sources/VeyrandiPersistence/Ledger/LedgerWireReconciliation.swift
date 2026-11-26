import Foundation
import VeyrandiCore

struct LedgerWireReconciliation: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let unit: LedgerWireReference
    let cutoff: LedgerWireDay
    let statement: LedgerWireMoney
    let ledger: LedgerWireMoney
    let generation: UInt64
    let adjustment: LedgerWireReference?

    init(_ value: Reconciliation) {
        id = value.id.rawValue; metadata = .init(value.metadata)
        unit = .init(value.accountUnit); cutoff = .init(value.cutoff)
        statement = .init(value.statement); ledger = .init(value.ledger)
        generation = value.basis.ledgerGeneration.rawValue
        adjustment = value.adjustment.map(LedgerWireReference.init)
    }

    func value(units: [UUID: AccountUnit]) throws -> Reconciliation {
        guard let target = units[unit.id], target.metadata.spaceID.rawValue == unit.space else {
            throw LedgerPersistenceError.invalidArchive
        }
        return try .init(
            id: .init(id), metadata: metadata.value(),
            basis: .init(
                unit: target, cutoff: cutoff.value(), statement: statement.value(), ledger: ledger.value(),
                ledgerGeneration: .init(generation)), adjustment: adjustment?.value())
    }
}
