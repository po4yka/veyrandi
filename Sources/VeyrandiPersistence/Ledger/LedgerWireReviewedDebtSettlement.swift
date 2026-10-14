import Foundation
import VeyrandiCore

struct LedgerWireReviewedDebtSettlement: Codable {
    let basis: LedgerWireCalculationBasis
    let source: LedgerWireDebtPlan
    let event: LedgerWireEvent
    let settlement: LedgerWireDebtSettlement
    let cutoff: LedgerWireDay
    let timeZone: String
    let confirmedOverpayment: Bool
    init(_ value: ReviewedDebtSettlement) {
        basis = .init(value.basis); source = .init(value.source); event = .init(value.event)
        settlement = .init(value.settlement); cutoff = .init(value.cutoff)
        timeZone = value.timeZoneIdentifier; confirmedOverpayment = value.confirmedOverpayment
    }
    func value(units: [UUID: AccountUnit]) throws -> ReviewedDebtSettlement {
        try .init(
            basis: basis.value(), source: source.value(), event: event.value(units: units),
            settlement: settlement.value(), cutoff: cutoff.value(), timeZoneIdentifier: timeZone,
            confirmedOverpayment: confirmedOverpayment)
    }
}
