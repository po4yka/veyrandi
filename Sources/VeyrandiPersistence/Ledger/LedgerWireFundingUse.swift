import Foundation
import VeyrandiCore

struct LedgerWireFundingUse: Codable {
    enum Kind: Codable {
        case consumed(LedgerWireReference), released(Bool), reassigned(LedgerWireReference, Bool)
    }
    let id: UUID
    let metadata: LedgerWireMetadata
    let allocation: LedgerWireReference
    let money: LedgerWireMoney
    let kind: Kind
    let reason: String?

    init(_ value: FundingUse) {
        id = value.id.rawValue; metadata = .init(value.metadata); allocation = .init(value.allocation)
        money = .init(value.money); reason = value.reason
        switch value.kind {
        case .consumed(let reference): kind = .consumed(.init(reference))
        case .released(let confirmed): kind = .released(confirmed)
        case .reassigned(let target, let confirmed): kind = .reassigned(.init(target), confirmed)
        }
    }
    func value() throws -> FundingUse {
        let resolved: FundingUseKind
        switch kind {
        case .consumed(let reference): resolved = .consumed(reference.value())
        case .released(let confirmed): resolved = .released(confirmedProtectedRelease: confirmed)
        case .reassigned(let target, let confirmed):
            resolved = .reassigned(target.value(), confirmedProtectedRelease: confirmed)
        }
        return try .init(
            id: .init(id), metadata: metadata.value(), allocation: allocation.value(), money: money.value(),
            kind: resolved, reason: reason)
    }
}

struct LedgerWireReviewedUse: Codable {
    let basis: LedgerWireCalculationBasis
    let cutoff: LedgerWireDay
    let currency: String
    let budget: LedgerWireReference
    let period: LedgerWireReference
    let use: LedgerWireFundingUse
    let timeZone: String
    init(_ value: ReviewedFundingUse) {
        basis = .init(value.basis); cutoff = .init(value.cutoff); currency = value.currency.code
        budget = .init(value.budget); period = .init(value.period)
        use = .init(value.use); timeZone = value.timeZoneIdentifier
    }
    func value() throws -> ReviewedFundingUse {
        try .init(
            basis: basis.value(), cutoff: cutoff.value(), currency: Currency(code: currency),
            budget: budget.value(), period: period.value(), use: use.value(), timeZoneIdentifier: timeZone)
    }
}

struct LedgerWireReviewedPlanUse: Codable {
    let basis: LedgerWireCalculationBasis
    let cutoff: LedgerWireDay
    let currency: String
    let use: LedgerWireFundingUse
    let timeZone: String
    init(_ value: ReviewedPlanFundingUse) {
        basis = .init(value.basis); cutoff = .init(value.cutoff); currency = value.currency.code
        use = .init(value.use); timeZone = value.timeZoneIdentifier
    }
    func value() throws -> ReviewedPlanFundingUse {
        try .init(
            basis: basis.value(), cutoff: cutoff.value(), currency: Currency(code: currency), use: use.value(),
            timeZoneIdentifier: timeZone)
    }
}

struct LedgerWireReviewedGoalRelease: Codable {
    let basis: LedgerWireCalculationBasis
    let cutoff: LedgerWireDay
    let currency: String
    let goal: LedgerWireReference
    let use: LedgerWireFundingUse
    let timeZone: String
    init(_ value: ReviewedGoalRelease) {
        basis = .init(value.basis); cutoff = .init(value.cutoff); currency = value.currency.code
        goal = .init(value.goal); use = .init(value.use); timeZone = value.timeZoneIdentifier
    }
    func value() throws -> ReviewedGoalRelease {
        try .init(
            basis: basis.value(), cutoff: cutoff.value(), currency: Currency(code: currency), goal: goal.value(),
            use: use.value(), timeZoneIdentifier: timeZone)
    }
}
