import Foundation
import VeyrandiCore

struct LedgerWireReviewedInvestmentAction: Codable {
    let basis: LedgerWireCalculationBasis
    let asset: LedgerWireInvestmentAsset
    let source: LedgerWireInvestmentHolding
    let action: LedgerWireCorporateAction
    let adjustment: LedgerWireCorporateLots?
    let addedLot: LedgerWireCostLot?
    let addedCost: LedgerWireMoney?
    let treatment: LedgerWireCorporateBasis?
    let event: LedgerWireEvent?
    let reason: String?
    let cutoff: LedgerWireDay
    let timeZone: String
    init(_ value: ReviewedInvestmentAction) {
        basis = .init(value.basis); asset = .init(value.asset); source = .init(value.source)
        action = .init(value.action); adjustment = value.adjustment.map(LedgerWireCorporateLots.init)
        addedLot = value.addedLot.map(LedgerWireCostLot.init); addedCost = value.addedCost.map(LedgerWireMoney.init)
        treatment = value.treatment.map(LedgerWireCorporateBasis.init); event = value.event.map(LedgerWireEvent.init)
        reason = value.reason; cutoff = .init(value.cutoff); timeZone = value.timeZoneIdentifier
    }
    func value(units: [UUID: AccountUnit]) throws -> ReviewedInvestmentAction {
        try .init(
            basis: basis.value(), asset: asset.value(), source: source.value(), action: action.value(),
            adjustment: adjustment?.value(), addedLot: addedLot?.value(), addedCost: addedCost?.value(),
            treatment: treatment?.value(), event: event?.value(units: units), reason: reason, cutoff: cutoff.value(),
            timeZoneIdentifier: timeZone)
    }
}
