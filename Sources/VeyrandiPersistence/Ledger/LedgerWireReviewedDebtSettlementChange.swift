import Foundation
import VeyrandiCore

struct LedgerWireReviewedDebtSettlementChange: Codable {
    let basis: LedgerWireCalculationBasis
    let source: LedgerWireDebtPlan
    let waiver: LedgerWireDebtSettlement?
    let reversal: UUID?
    let reason: String
    let cutoff: LedgerWireDay
    let timeZone: String
    init(_ value: ReviewedDebtSettlementChange) {
        basis = .init(value.basis); source = .init(value.source); reason = value.reason
        cutoff = .init(value.cutoff); timeZone = value.timeZoneIdentifier
        switch value.change {
        case .waiver(let dated): waiver = .init(dated); reversal = nil
        case .reversal(let id): waiver = nil; reversal = id.rawValue
        }
    }
    func value() throws -> ReviewedDebtSettlementChange {
        let change: DebtSettlementChange
        switch (waiver, reversal) {
        case (let waiver?, nil): change = .waiver(try waiver.value())
        case (nil, let reversal?): change = .reversal(.init(reversal))
        default: throw LedgerPersistenceError.invalidArchive
        }
        return try .init(
            basis: basis.value(), source: source.value(), change: change, reason: reason, cutoff: cutoff.value(),
            timeZoneIdentifier: timeZone)
    }
}
