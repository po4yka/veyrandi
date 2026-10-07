extension LedgerEvent {
    func validateConversions() throws {
        guard Set(content.conversionRates.map(\.id)).count == content.conversionRates.count,
            Set(content.conversionRates.map(\.pair)).count == content.conversionRates.count
        else { throw DomainValidationError.duplicateIdentity }
        // Consumers select a rate dated on or before the financial date, so a later rate would be invisible.
        for rate in content.conversionRates where rate.provenance.date > dates.financialDate {
            throw DomainValidationError.invalidValue("conversion rate date")
        }
        for component in components {
            let related = movements.filter { $0.component.id == component.id }
            guard !related.isEmpty else { throw DomainValidationError.missingReference("component movement") }
            for movement in related where movement.amount.currency != component.amount.currency {
                let pair = CurrencyPair(source: component.amount.currency, destination: movement.amount.currency)
                guard content.conversionRates.contains(where: { $0.pair == pair }) else {
                    throw DomainValidationError.missingReference("accepted conversion basis")
                }
            }
        }
    }
}

extension LedgerEvent {
    func validateMovementMoney() throws {
        for component in components {
            let related = movements.filter { $0.component.id == component.id }
            let groups = Dictionary(grouping: related, by: { $0.amount.currency })
            if component.purpose != .transferPrincipal, groups.count > 1 {
                throw DomainValidationError.invalidValue("mixed-denomination component needs separate parts")
            }
            try validateDirection(related, purpose: component.purpose)
            for (currency, group) in groups {
                let expected = try convertedBasis(component.amount, currency: currency)
                var total = Money(.zero, currency: currency)
                var received = total
                for movement in group {
                    total = try total.adding(movement.amount)
                    if movement.amount.isPositive { received = try received.adding(movement.amount) }
                }
                if [.transferPrincipal, .debtPrincipal].contains(component.purpose), total.isZero {
                    guard Set(group.map(\.accountUnit)).count >= 2 else {
                        throw DomainValidationError.invalidValue("principal settlement sides")
                    }
                    guard received == expected else { throw DomainValidationError.invalidValue("transfer amount") }
                } else {
                    let magnitude = try total.isNegative ? total.negated() : total
                    guard magnitude == expected else {
                        throw DomainValidationError.invalidValue("component movement amount")
                    }
                }
            }
        }
    }

    private func convertedBasis(_ amount: Money, currency: Currency) throws -> Money {
        guard amount.currency != currency else { return amount }
        let pair = CurrencyPair(source: amount.currency, destination: currency)
        guard let basis = content.conversionRates.first(where: { $0.pair == pair }) else {
            throw DomainValidationError.missingReference("accepted conversion basis")
        }
        return try MoneyCalculations.converted(amount, using: basis).money
    }

    private func validateDirection(_ movements: [AccountMovement], purpose: ComponentPurpose) throws {
        if purpose == .interest {
            guard movements.allSatisfy({ $0.amount.isPositive }) || movements.allSatisfy({ $0.amount.isNegative })
            else {
                throw DomainValidationError.invalidValue("mixed interest direction")
            }
        }
        let debits: Set<ComponentPurpose> = [.expense, .fee, .depositExposure, .retainedDeposit]
        let credits: Set<ComponentPurpose> = [.income, .refund, .depositReturn]
        if debits.contains(purpose), !movements.allSatisfy({ $0.amount.isNegative }) {
            throw DomainValidationError.invalidValue("debit component direction")
        }
        if credits.contains(purpose), !movements.allSatisfy({ $0.amount.isPositive }) {
            throw DomainValidationError.invalidValue("credit component direction")
        }
    }
}

extension LedgerEvent {
    func validateTransferTopology() throws {
        let principal = components.filter { $0.purpose == .transferPrincipal }
        switch content.annotations.transferTopology {
        case .local:
            if !principal.isEmpty { try validateTransferPrincipal() }
        case .bilateralSide(_, let direction):
            guard principal.count == 1, let component = principal.first else {
                throw DomainValidationError.invalidValue("bilateral event principal")
            }
            let sides = movements.filter { $0.component.id == component.id }
            guard sides.count == 1, let side = sides.first else {
                throw DomainValidationError.invalidValue("bilateral event side")
            }
            let validDirection = direction == .outgoing ? side.amount.isNegative : side.amount.isPositive
            guard validDirection else { throw DomainValidationError.invalidValue("bilateral event direction") }
        }
    }
}
