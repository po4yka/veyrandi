extension LedgerRestoreMapper {
    func debtPlan(_ value: DebtPlan) throws -> DebtPlan {
        let definition = value.debt.definition
        let debt = try Debt(
            id: id(value.debt.id), metadata: metadata(value.debt.metadata),
            definition: .init(
                name: definition.name, direction: definition.direction, principal: definition.principal,
                liabilityAccount: definition.liabilityAccount.map(reference),
                repaymentTarget: definition.repaymentTarget.map(reference)))
        let terms = try value.terms.map { term in
            try DebtTerms(
                id: id(term.id), metadata: metadata(term.metadata), debt: reference(term.debt),
                effective: term.effective, annualRate: term.annualRate)
        }
        return try .init(
            debt: debt, opened: value.opened, terms: terms, settlements: value.settlements.map(debtSettlement),
            fees: value.fees, policy: value.policy)
    }
    func debtSettlement(_ value: DatedDebtSettlement) throws -> DatedDebtSettlement {
        let settlement = value.settlement
        let kind: DebtSettlementKind
        switch settlement.kind {
        case .payment(let actual): kind = .payment(try reference(actual))
        case .waiver: kind = .waiver
        case .writeOff: kind = .writeOff
        }
        let amounts = settlement.amounts
        let restored = try DebtSettlement(
            id: id(settlement.id), metadata: metadata(settlement.metadata), debt: reference(settlement.debt),
            kind: kind,
            amounts: .init(
                principal: amounts.principal, interest: amounts.interest, fees: amounts.fees,
                actualMoney: amounts.actualMoney, exchangeRate: amounts.exchangeRate.map(rate)))
        return try .init(
            restored, date: value.date,
            actualParts: value.actualParts.map {
                try .init(component: reference($0.component), actualMoney: $0.actualMoney, portion: $0.portion)
            })
    }
}
