enum DebtCalculationValidation {
    /// Scope and identity checks. They run for every debt, including an inactive one.
    static func validateScope(_ input: DebtCalculationInput, space: SpaceID) throws {
        try CapitalArithmetic.scoped(input.terms, space: space)
        try CapitalArithmetic.scoped(input.settlements.map(\.settlement), space: space)
        try CapitalArithmetic.scoped(input.events, space: space)
    }

    /// Record checks. They run only for a debt with financial effect.
    static func validateRecords(_ input: DebtCalculationInput) throws {
        try PlanningValidation.unique(input.events.flatMap { $0.components.map(\.id) })
        try validateTerms(input)
        try validateFees(input)
        try validateSettlements(input)
    }

    private static func validateTerms(_ input: DebtCalculationInput) throws {
        let terms = input.terms.filter { $0.metadata.state.hasFinancialEffect }.sorted {
            $0.effective.start < $1.effective.start
        }
        for (index, term) in terms.enumerated() {
            guard term.debt.id == input.debt.id else {
                throw DomainValidationError.missingReference("debt terms owner")
            }
            if index > 0, terms[index - 1].effective.end >= term.effective.start {
                throw DomainValidationError.invalidValue("overlapping debt terms")
            }
        }
    }

    private static func validateFees(_ input: DebtCalculationInput) throws {
        for fee in input.fees {
            try fee.amount.require(currency: input.debt.definition.principal.currency)
            guard fee.date >= input.opened else { throw DomainValidationError.invalidValue("debt fee date") }
        }
    }

    private static func validateSettlements(_ input: DebtCalculationInput) throws {
        var actualUse: [ScopedReference<EventComponent>: Money] = [:]
        let index = DebtEventIndex(input.events)
        for dated in input.settlements {
            let settlement = dated.settlement
            guard settlement.debt.id == input.debt.id else {
                throw DomainValidationError.invalidValue("dated debt settlement")
            }
            // A trashed settlement has no financial effect, so its date and currency are not checked.
            guard settlement.metadata.state.hasFinancialEffect else { continue }
            guard dated.date >= input.opened else { throw DomainValidationError.invalidValue("dated debt settlement") }
            try settlement.amounts.principal.require(currency: input.debt.definition.principal.currency)
            if case .payment(let reference) = settlement.kind {
                try validateActual(dated, input: input, index: index, reference: reference, used: &actualUse)
            } else if !dated.actualParts.isEmpty {
                throw DomainValidationError.invalidValue("noncash actual parts")
            }
        }
    }

    private static func validateActual(
        _ dated: DatedDebtSettlement, input: DebtCalculationInput, index: DebtEventIndex,
        reference: ScopedReference<EventComponent>,
        used: inout [ScopedReference<EventComponent>: Money]
    ) throws {
        let parts = try actualParts(dated)
        guard parts.contains(where: { $0.component == reference }), let actual = dated.settlement.amounts.actualMoney
        else {
            throw DomainValidationError.missingReference("debt payment root actual")
        }
        try PlanningValidation.unique(parts.map(\.component))
        var amounts: [DebtSettlementPortion: Money] = [:]
        for part in parts {
            let purpose = try validatePart(part, date: dated.date, input: input, index: index, used: &used)
            amounts[purpose] = try (amounts[purpose] ?? Money(.zero, currency: actual.currency)).adding(
                part.actualMoney)
        }
        let total = try PlanningValidation.total(parts.map(\.actualMoney), currency: actual.currency)
        guard total == actual else { throw DomainValidationError.invalidValue("debt actual part total") }
        let targets: [(DebtSettlementPortion, Money)] = [
            (.principal, dated.settlement.amounts.principal),
            (.interest, dated.settlement.amounts.interest), (.fees, dated.settlement.amounts.fees),
        ]
        let rate = dated.settlement.amounts.exchangeRate
        if actual.currency == input.debt.definition.principal.currency {
            for (purpose, target) in targets {
                let source = amounts[purpose] ?? Money(.zero, currency: actual.currency)
                try PlanningValidation.conversion(source: source, target: target, rate: rate)
            }
            return
        }
        let expected = try DebtPortionAllocation.allocate(
            sources: amounts, target: input.debt.definition.principal.currency, rate: rate)
        for (purpose, target) in targets
        where (expected[purpose] ?? Money(.zero, currency: target.currency)) != target {
            throw DomainValidationError.invalidValue("converted coverage")
        }
    }

    static func actualParts(_ dated: DatedDebtSettlement) throws -> [DebtActualPart] {
        if !dated.actualParts.isEmpty { return dated.actualParts }
        guard case .payment(let reference) = dated.settlement.kind,
            let actual = dated.settlement.amounts.actualMoney
        else { return [] }
        return [try DebtActualPart(component: reference, actualMoney: actual)]
    }

    private static func validatePart(
        _ part: DebtActualPart, date: FinancialDate, input: DebtCalculationInput, index: DebtEventIndex,
        used: inout [ScopedReference<EventComponent>: Money]
    ) throws -> DebtSettlementPortion {
        try part.component.require(spaceID: input.debt.metadata.spaceID)
        guard let entry = index[part.component], entry.event.metadata.state.hasFinancialEffect,
            entry.event.dates.financialDate == date
        else {
            throw DomainValidationError.missingReference("debt settlement actual")
        }
        let component = entry.component
        let portion = try resolvedPortion(part, component: component, direction: input.debt.definition.direction)
        let movements = entry.movements
        let limit = try actualLimit(component: component, movements: movements, debt: input.debt)
        try part.actualMoney.require(currency: component.amount.currency)
        let total = try (used[part.component] ?? Money(.zero, currency: part.actualMoney.currency)).adding(
            part.actualMoney)
        guard total.amount <= limit.amount else { throw DomainValidationError.outOfRange("debt actual cap") }
        used[part.component] = total
        return portion
    }

    /// The limit for a debt: a balanced principal needs the debt's linked liability account.
    static func actualLimit(component: EventComponent, movements: [AccountMovement], debt: Debt) throws -> Money {
        let direction = debt.definition.direction
        guard
            debt.definition.liabilityAccount != nil
                || movements.allSatisfy({ $0.amount.isNegative == (direction == .owed) })
        else { throw DomainValidationError.invalidValue("debt settlement direction") }
        return try actualLimit(
            component: component, movements: movements, direction: direction,
            linkedAccount: debt.definition.liabilityAccount)
    }

    /// The amount of a repayment actual that one debt may claim. A balanced debtPrincipal component (net zero)
    /// is limited to its linked side: the movements at `linkedAccount`, or without one the movements that
    /// have the sign of the debt's repayment.
    static func actualLimit(
        component: EventComponent, movements: [AccountMovement], direction: DebtDirection,
        linkedAccount: ScopedReference<AccountUnit>?
    ) throws -> Money {
        let outgoing = direction == .owed
        guard !movements.isEmpty else { throw DomainValidationError.missingReference("debt settlement movements") }
        if movements.allSatisfy({ $0.amount.isNegative == outgoing }) { return component.amount }
        guard component.purpose == .debtPrincipal,
            movements.allSatisfy({ $0.amount.currency == component.amount.currency })
        else { throw DomainValidationError.invalidValue("debt settlement direction") }
        let isLinked: (AccountMovement) -> Bool = { movement in
            linkedAccount.map { movement.accountUnit == $0 } ?? (movement.amount.isNegative != outgoing)
        }
        let linked = movements.filter(isLinked)
        guard !linked.isEmpty, linked.allSatisfy({ $0.amount.isNegative != outgoing }),
            movements.contains(where: { !isLinked($0) && $0.amount.isNegative == outgoing })
        else { throw DomainValidationError.invalidValue("debt settlement liability side") }
        let net = try movements.reduce(Money(.zero, currency: component.amount.currency)) {
            try $0.adding($1.amount)
        }
        guard net.isZero else { throw DomainValidationError.invalidValue("unbalanced debt settlement") }
        let amount = try linked.reduce(Money(.zero, currency: component.amount.currency)) { try $0.adding($1.amount) }
        return try amount.isNegative ? amount.negated() : amount
    }

    private static func resolvedPortion(
        _ part: DebtActualPart, component: EventComponent,
        direction: DebtDirection
    ) throws -> DebtSettlementPortion {
        let inferred: DebtSettlementPortion
        switch component.purpose {
        case .debtPrincipal: inferred = .principal
        case .interest: inferred = .interest
        case .fee: inferred = .fees
        case .income:
            guard direction == .receivable, part.portion == .fees else {
                throw DomainValidationError.invalidValue("debt income portion")
            }
            inferred = .fees
        default: throw DomainValidationError.invalidValue("debt settlement purpose")
        }
        guard part.portion == nil || part.portion == inferred else {
            throw DomainValidationError.invalidValue("debt actual portion mismatch")
        }
        return inferred
    }
}
