import Foundation
import VeyrandiCore

struct LedgerWireReviewedInvestmentTrade: Codable {
    struct Selected: Codable {
        let lot: LedgerWireReference
        let quantity: String
        init(_ value: SpecificLotQuantity) { lot = .init(value.lot); quantity = value.quantity.canonicalString }
        func value() throws -> SpecificLotQuantity { try .init(lot: lot.value(), quantity: .init(quantity)) }
    }
    let basis: LedgerWireCalculationBasis
    let source: LedgerWireInvestmentHolding
    let event: LedgerWireEvent
    let movement: LedgerWireAssetMovement
    let trade: LedgerWireTrade
    let acquisitionID: UUID
    let disposalIDs: [LedgerWireInvestmentKey<UUID>]
    let selected: [Selected]
    let cutoff: LedgerWireDay
    let timeZone: String
    init(_ value: ReviewedInvestmentTrade) {
        basis = .init(value.basis); source = .init(value.source); event = .init(value.event)
        movement = .init(value.movement); trade = .init(value.trade); acquisitionID = value.acquisitionLotID.rawValue
        disposalIDs = value.disposalIDs.map { .init($0.key.rawValue, $0.value.rawValue) }
        selected = value.selectedLots.map(Selected.init); cutoff = .init(value.cutoff)
        timeZone = value.timeZoneIdentifier
    }
    func value(units: [UUID: AccountUnit]) throws -> ReviewedInvestmentTrade {
        try .init(
            basis: basis.value(), source: source.value(), event: event.value(units: units), movement: movement.value(),
            trade: trade.value(), acquisitionLotID: .init(acquisitionID),
            disposalIDs: LedgerWireInvestmentKey.decode(disposalIDs, using: { EntityID<LotDisposal>($0) }),
            selectedLots: selected.map { try $0.value() }, cutoff: cutoff.value(), timeZoneIdentifier: timeZone)
    }
}
