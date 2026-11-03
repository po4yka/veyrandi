import Foundation
import VeyrandiCore

struct LedgerWireReviewedInvestmentReversal: Codable {
    let basis: LedgerWireCalculationBasis
    let source: LedgerWireInvestmentHolding
    let trade: UUID
    let reason: String
    let cutoff: LedgerWireDay
    let timeZone: String
    init(_ value: ReviewedInvestmentReversal) {
        basis = .init(value.basis); source = .init(value.source); trade = value.trade.rawValue
        reason = value.reason; cutoff = .init(value.cutoff); timeZone = value.timeZoneIdentifier
    }
    func value() throws -> ReviewedInvestmentReversal {
        try .init(
            basis: basis.value(), source: source.value(), trade: .init(trade), reason: reason, cutoff: cutoff.value(),
            timeZoneIdentifier: timeZone)
    }
}
