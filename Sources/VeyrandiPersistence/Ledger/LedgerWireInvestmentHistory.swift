import Foundation
import VeyrandiCore

struct LedgerWireAssetMovement: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let position: LedgerWireReference
    let kind: String
    let quantity: String
    let date: LedgerWireDay
    let event: LedgerWireReference?
    init(_ value: AssetMovement) {
        id = value.id.rawValue; metadata = .init(value.metadata); position = .init(value.position)
        kind = value.definition.kind.rawValue; quantity = value.definition.quantity.canonicalString
        date = .init(value.definition.date); event = value.definition.cashEvent.map(LedgerWireReference.init)
    }
    func value() throws -> AssetMovement {
        guard let kind = AssetMovementKind(rawValue: kind) else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            id: .init(id), metadata: metadata.value(), position: position.value(),
            definition: .init(kind: kind, quantity: .init(quantity), date: date.value(), cashEvent: event?.value()))
    }
}
struct LedgerWireCostLot: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let position: LedgerWireReference
    let date: LedgerWireDay
    let quantity: String
    let cost: LedgerWireMoney?
    init(_ value: CostLot) {
        id = value.id.rawValue; metadata = .init(value.metadata); position = .init(value.position)
        date = .init(value.basis.acquired); quantity = value.basis.quantity.canonicalString
        cost = value.basis.cost.map(LedgerWireMoney.init)
    }
    func value() throws -> CostLot {
        try .init(
            id: .init(id), metadata: metadata.value(), position: position.value(),
            basis: .init(acquired: date.value(), quantity: .init(quantity), cost: cost?.value()))
    }
}
struct LedgerWireTrade: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let position: LedgerWireReference
    let event: LedgerWireReference
    let side: String
    let quantity: String
    let gross: LedgerWireMoney
    let fees: LedgerWireMoney
    let date: LedgerWireDay
    init(_ value: Trade) {
        id = value.id.rawValue; metadata = .init(value.metadata); position = .init(value.position)
        event = .init(value.cashEvent); side = value.terms.side.rawValue
        quantity = value.terms.quantity.canonicalString
        gross = .init(value.terms.gross); fees = .init(value.terms.fees); date = .init(value.terms.date)
    }
    func value() throws -> Trade {
        guard let side = TradeSide(rawValue: side) else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            id: .init(id), metadata: metadata.value(), position: position.value(), cashEvent: event.value(),
            terms: .init(
                side: side, quantity: .init(quantity), gross: gross.value(), fees: fees.value(), date: date.value()))
    }
}
struct LedgerWireLotDisposal: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let lot: LedgerWireReference
    let trade: LedgerWireReference
    let quantity: String
    init(_ value: LotDisposal) {
        id = value.id.rawValue; metadata = .init(value.metadata); lot = .init(value.lot)
        trade = .init(value.trade); quantity = value.quantity.canonicalString
    }
    func value() throws -> LotDisposal {
        try .init(
            id: .init(id), metadata: metadata.value(), lot: lot.value(), trade: trade.value(), quantity: .init(quantity)
        )
    }
}
