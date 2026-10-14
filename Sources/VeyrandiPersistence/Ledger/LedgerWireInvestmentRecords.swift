import Foundation
import VeyrandiCore

struct LedgerWireInvestmentKey<Value: Codable>: Codable {
    let id: UUID
    let value: Value
    init(_ id: UUID, _ value: Value) { self.id = id; self.value = value }
    static func decode<Entity: DomainEntity, Output>(
        _ records: [Self], using transform: (Value) throws -> Output
    ) throws -> [EntityID<Entity>: Output] {
        guard Set(records.map(\.id)).count == records.count else { throw LedgerPersistenceError.invalidArchive }
        return try Dictionary(uniqueKeysWithValues: records.map { (EntityID<Entity>($0.id), try transform($0.value)) })
    }
}
struct LedgerWireInvestmentRecords: Codable {
    struct Selection: Codable {
        let trade: LedgerWireReference
        let components: [LedgerWireReference]
        init(_ value: TradeCashSelection) {
            trade = .init(value.trade); components = value.components.map(LedgerWireReference.init)
        }
        func value() throws -> TradeCashSelection {
            try .init(trade: trade.value(), components: components.map { $0.value() })
        }
    }
    let movements: [LedgerWireAssetMovement]
    let lots: [LedgerWireCostLot]
    let trades: [LedgerWireTrade]
    let disposals: [LedgerWireLotDisposal]
    let acquisitions: [LedgerWireInvestmentKey<LedgerWireReference>]
    let selections: [Selection]
    let corporateLots: [LedgerWireCorporateLots]
    let movementCosts: [LedgerWireInvestmentKey<LedgerWireInvestmentQuantity>]
    let treatments: [LedgerWireInvestmentKey<LedgerWireCorporateBasis>]
    let adjustmentCosts: [LedgerWireInvestmentKey<LedgerWireMoney>]
    init(_ value: InvestmentHoldingRecords) {
        movements = value.movements.map(LedgerWireAssetMovement.init); lots = value.lots.map(LedgerWireCostLot.init)
        trades = value.trades.map(LedgerWireTrade.init); disposals = value.disposals.map(LedgerWireLotDisposal.init)
        acquisitions = value.acquisitionTrades.map { .init($0.key.rawValue, .init($0.value)) }
        selections = value.cashSelections.map(Selection.init)
        corporateLots = value.corporateLots.map(LedgerWireCorporateLots.init)
        movementCosts = value.movementCosts.map { .init($0.key.rawValue, .init($0.value)) }
        treatments = value.basisTreatments.map { .init($0.key.rawValue, .init($0.value)) }
        adjustmentCosts = value.adjustmentCosts.map { .init($0.key.rawValue, .init($0.value)) }
    }
    func value() throws -> InvestmentHoldingRecords {
        try .init(
            movements: movements.map { try $0.value() }, lots: lots.map { try $0.value() },
            trades: trades.map { try $0.value() }, disposals: disposals.map { try $0.value() },
            acquisitionTrades: LedgerWireInvestmentKey.decode(acquisitions, using: { $0.value() }),
            cashSelections: selections.map { try $0.value() }, corporateLots: corporateLots.map { try $0.value() },
            movementCosts: LedgerWireInvestmentKey.decode(movementCosts, using: { try $0.value() }),
            basisTreatments: LedgerWireInvestmentKey.decode(treatments, using: { try $0.value() }),
            adjustmentCosts: LedgerWireInvestmentKey.decode(adjustmentCosts, using: { try $0.value() }))
    }
}
