import Foundation
import VeyrandiCore

struct LedgerWireReviewedActionReversal: Codable {
    let basis: LedgerWireCalculationBasis
    let source: LedgerWireInvestmentHolding
    let action: UUID
    let reason: String
    let cutoff: LedgerWireDay
    let timeZone: String
    init(_ value: ReviewedInvestmentActionReversal) {
        basis = .init(value.basis); source = .init(value.source); action = value.action.rawValue
        reason = value.reason; cutoff = .init(value.cutoff); timeZone = value.timeZoneIdentifier
    }
    func value() throws -> ReviewedInvestmentActionReversal {
        try .init(
            basis: basis.value(), source: source.value(), action: .init(action), reason: reason,
            cutoff: cutoff.value(), timeZoneIdentifier: timeZone)
    }
}
