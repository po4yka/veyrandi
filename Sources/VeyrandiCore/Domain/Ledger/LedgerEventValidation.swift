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
            // A retained deposit moves no money, so nothing converts it.
            for movement in related
            where movement.amount.currency != component.amount.currency && component.purpose != .retainedDeposit {
                _ = try convertedBasis(component, currency: movement.amount.currency)
            }
        }
    }
}

extension LedgerEvent {
    func validateMovementMoney() throws {
        for component in components {
            let related = movements.filter { $0.component.id == component.id }
            if component.purpose == .retainedDeposit {
                try validateNeutralRetention(related)
            } else {
                try validateMovementMoney(of: component, related)
            }
        }
    }

    private func validateMovementMoney(of component: EventComponent, _ related: [AccountMovement]) throws {
        let groups = Dictionary(grouping: related, by: { $0.amount.currency })
        if component.purpose != .transferPrincipal, groups.count > 1 {
            throw DomainValidationError.invalidValue("mixed-denomination component needs separate parts")
        }
        try validateDirection(related, purpose: component.purpose)
        // The return of a deposit needs the other returns of that deposit: see `DepositReturnCash`.
        let isForeign = groups.keys.contains { $0 != component.amount.currency }
        if component.purpose == .depositReturn, content.annotations.settles != nil, isForeign { return }
        let isPrincipal = [.transferPrincipal, .debtPrincipal].contains(component.purpose)
        let nets = try unitNets(related)
        if component.purpose == .transferPrincipal, groups.count > 1 {
            try validateCrossCurrencySides(nets)
        }
        // Sorted so that the first reported error does not depend on hash order.
        for currency in groups.keys.sorted(by: { $0.code < $1.code }) {
            let expected = try convertedBasis(component, currency: currency)
            var total = Money(.zero, currency: currency)
            for movement in groups[currency] ?? [] { total = try total.adding(movement.amount) }
            if isPrincipal, total.isZero {
                // Offsetting movements on one unit net out, so they cannot stand for a second side.
                let currencyNets = nets.filter { $0.currency == currency && !$0.isZero }
                guard currencyNets.count >= 2 else {
                    throw DomainValidationError.invalidValue("principal settlement sides")
                }
                var received = Money(.zero, currency: currency)
                for net in currencyNets where net.isPositive { received = try received.adding(net) }
                guard received == expected else { throw DomainValidationError.invalidValue("transfer amount") }
            } else {
                let magnitude = try total.isNegative ? total.negated() : total
                guard magnitude == expected else {
                    throw DomainValidationError.invalidValue("component movement amount")
                }
            }
        }
    }

    /// A retained deposit reclassifies money that its deposit exposure already took, so it moves none.
    private func validateNeutralRetention(_ movements: [AccountMovement]) throws {
        guard movements.allSatisfy(\.amount.isZero) else {
            throw DomainValidationError.invalidValue("retained deposit cash movement")
        }
    }

    /// Totals the movements of one component per account unit.
    private func unitNets(_ movements: [AccountMovement]) throws -> [Money] {
        var nets: [ScopedReference<AccountUnit>: Money] = [:]
        for movement in movements {
            nets[movement.accountUnit] = try
                (nets[movement.accountUnit] ?? Money(.zero, currency: movement.amount.currency))
                .adding(movement.amount)
        }
        return Array(nets.values)
    }

    /// A cross-currency transfer moves value out of one currency and into one other currency.
    private func validateCrossCurrencySides(_ nets: [Money]) throws {
        let byCurrency = Dictionary(grouping: nets.filter { !$0.isZero }, by: \.currency)
        let outgoing = byCurrency.values.filter { $0.allSatisfy(\.isNegative) }
        let incoming = byCurrency.values.filter { $0.allSatisfy(\.isPositive) }
        guard byCurrency.count == 2, outgoing.count == 1, incoming.count == 1 else {
            throw DomainValidationError.invalidValue("cross-currency transfer sides")
        }
    }

    /// A deposit keeps the rate that it accepted, also as an exact inverse. Another entry stores its direct rate.
    private func convertedBasis(_ component: EventComponent, currency: Currency) throws -> Money {
        let amount = component.amount
        guard amount.currency != currency else { return amount }
        let pair = CurrencyPair(source: amount.currency, destination: currency)
        if [.depositExposure, .depositReturn].contains(component.purpose) {
            guard
                let rate = try ExchangeSelection.select(
                    pair: pair, asOf: dates.financialDate, rates: content.conversionRates)
            else { throw DomainValidationError.missingReference("accepted conversion basis") }
            let total = try ExactRational(amount.amount).multiplied(by: rate.multiplier)
                .quantized(using: DecimalQuantization(scale: currency.minorUnits)).value
            return try Money(total, currency: currency)
        }
        guard let basis = content.conversionRates.first(where: { $0.pair == pair }) else {
            throw DomainValidationError.missingReference("accepted conversion basis")
        }
        return try MoneyCalculations.converted(amount, using: basis).money
    }

    private func validateDirection(_ movements: [AccountMovement], purpose: ComponentPurpose) throws {
        guard movements.allSatisfy({ !$0.amount.isZero }) else {
            throw DomainValidationError.invalidValue("zero money movement")
        }
        if purpose == .interest {
            guard movements.allSatisfy({ $0.amount.isPositive }) || movements.allSatisfy({ $0.amount.isNegative })
            else {
                throw DomainValidationError.invalidValue("mixed interest direction")
            }
        }
        let debits: Set<ComponentPurpose> = [.expense, .fee, .depositExposure]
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
