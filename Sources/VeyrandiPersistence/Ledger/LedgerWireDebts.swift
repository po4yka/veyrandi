import Foundation
import VeyrandiCore

struct LedgerWireDebt: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let name: String
    let direction: String
    let principal: LedgerWireMoney
    let liability: LedgerWireReference?
    let target: LedgerWireReference?
    init(_ value: Debt) {
        id = value.id.rawValue; metadata = .init(value.metadata); name = value.definition.name
        direction = value.definition.direction.rawValue; principal = .init(value.definition.principal)
        liability = value.definition.liabilityAccount.map(LedgerWireReference.init)
        target = value.definition.repaymentTarget.map(LedgerWireReference.init)
    }
    func value() throws -> Debt {
        guard let direction = DebtDirection(rawValue: direction) else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            id: .init(id), metadata: metadata.value(),
            definition: .init(
                name: name, direction: direction, principal: principal.value(),
                liabilityAccount: liability?.value(), repaymentTarget: target?.value()))
    }
}
struct LedgerWireDebtTerms: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let debt: LedgerWireReference
    let start: LedgerWireDay
    let end: LedgerWireDay
    let annualRate: String
    init(_ value: DebtTerms) {
        id = value.id.rawValue; metadata = .init(value.metadata); debt = .init(value.debt)
        start = .init(value.effective.start); end = .init(value.effective.end)
        annualRate = value.annualRate.canonicalString
    }
    func value() throws -> DebtTerms {
        try .init(
            id: .init(id), metadata: metadata.value(), debt: debt.value(),
            effective: .init(start: start.value(), end: end.value()), annualRate: .init(annualRate))
    }
}
struct LedgerWireDebtPlan: Codable {
    struct Fee: Codable {
        let date: LedgerWireDay
        let amount: LedgerWireMoney
        init(_ value: DatedDebtFee) { date = .init(value.date); amount = .init(value.amount) }
        func value() throws -> DatedDebtFee { try .init(date: date.value(), amount: amount.value()) }
    }
    let debt: LedgerWireDebt
    let opened: LedgerWireDay
    let terms: [LedgerWireDebtTerms]
    let settlements: [LedgerWireDebtSettlement]
    let fees: [Fee]
    let dayCount: String
    let interestFree: Bool
    let initialFees: LedgerWireMoney?
    let repayment: LedgerWireDebtRepayment
    let payoff: LedgerWireDebtPayoff?
    init(_ value: DebtPlan) {
        debt = .init(value.debt); opened = .init(value.opened); terms = value.terms.map(LedgerWireDebtTerms.init)
        settlements = value.settlements.map(LedgerWireDebtSettlement.init); fees = value.fees.map(Fee.init)
        dayCount = value.policy.dayCount.rawValue; interestFree = value.policy.accrual == .interestFree
        initialFees = value.policy.initialFees.map(LedgerWireMoney.init)
        repayment = .init(value.repayment); payoff = value.payoff.map(LedgerWireDebtPayoff.init)
    }
    func value() throws -> DebtPlan {
        guard let dayCount = DepositDayCount(rawValue: dayCount) else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            debt: debt.value(), opened: opened.value(), terms: terms.map { try $0.value() },
            settlements: settlements.map { try $0.value() }, fees: fees.map { try $0.value() },
            policy: .init(
                dayCount: dayCount, accrual: interestFree ? .interestFree : .datedTerms,
                initialFees: initialFees?.value()),
            repayment: repayment.value(), payoff: payoff?.value())
    }
}
