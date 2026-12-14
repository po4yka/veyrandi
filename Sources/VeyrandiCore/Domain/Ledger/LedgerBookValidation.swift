extension LedgerBook {
    func validateRead() throws -> LedgerMonetaryIndex {
        try validateCatalog()
        try validateSubscriptions()
        try validateRepeatingPayments()
        try validateCapital()
        try planning.validate(spaceID: spaceID, accounts: accounts, units: units, categories: catalog.categories)
        try planning.validateUses(spaceID: spaceID, events: events)
        try validateExecution()
        try requireUnique(accounts.map(\.id))
        try AccountUnit.validateUnique(units)
        try validateReconciliations()
        try validateRefundPurchases()
        try requireUnique(openings.map(\.id))
        try requireUnique(events.map(\.id))
        try requireUnique(events.compactMap { $0.metadata.state.hasFinancialEffect ? $0.bankImportRow : nil })
        try validateUnitsAndAnchors()
        try validateMovementReferences()
        try requireUniqueBilateralSides()
        try validateBalancedDebtAccounts()
        try validateCurrencies()
        var bounds = LedgerMonetaryIndex(units: units)
        for opening in openings where opening.metadata.state.hasFinancialEffect {
            try bounds.start(opening)
        }
        for position in index.byDate.reversed() where eventRows[position].metadata.state.hasFinancialEffect {
            try bounds.add(eventRows[position])
        }
        try validateDepositSettlements()
        return bounds
    }

    private func validateUnitsAndAnchors() throws {
        let accountMap = Dictionary(uniqueKeysWithValues: accounts.map { ($0.id, $0) })
        let unitMap = Dictionary(uniqueKeysWithValues: units.map { ($0.id, $0) })
        var anchorUnits = Set<ScopedReference<AccountUnit>>()
        for unit in units {
            guard let account = accountMap[unit.account.id] else {
                throw DomainValidationError.missingReference("unit account")
            }
            if unit.metadata.state.hasFinancialEffect, !account.metadata.state.hasFinancialEffect {
                throw DomainValidationError.invalidState("removed unit account")
            }
        }
        for opening in openings {
            guard let unit = unitMap[opening.accountUnit.id] else {
                throw DomainValidationError.missingReference("opening unit")
            }
            try opening.amount.require(currency: unit.currency)
            if opening.metadata.state.hasFinancialEffect {
                guard unit.metadata.state.hasFinancialEffect else {
                    throw DomainValidationError.invalidState("removed opening unit")
                }
                guard anchorUnits.insert(opening.accountUnit).inserted else {
                    throw DomainValidationError.duplicateIdentity
                }
            }
        }
    }

    private func validateMovementReferences() throws {
        let unitMap = Dictionary(uniqueKeysWithValues: units.map { ($0.id, $0) })
        try requireUnique(events.flatMap { $0.components.map(\.id) })
        try requireUnique(events.flatMap { $0.movements.map(\.id) })
        try requireUnique(events.flatMap { $0.content.classifications.map(\.id) })
        try requireConsistentExchangeBases()
        for event in events {
            for movement in event.movements {
                guard let unit = unitMap[movement.accountUnit.id] else {
                    throw DomainValidationError.missingReference("movement unit")
                }
                try movement.amount.require(currency: unit.currency)
                if event.metadata.state.hasFinancialEffect, !unit.metadata.state.hasFinancialEffect {
                    throw DomainValidationError.invalidState("removed movement unit")
                }
            }
        }
    }

    private func validateCurrencies() throws {
        var currencyMap: [String: Currency] = [:]
        let moneyCurrencies =
            openings.map { $0.amount.currency }
            + events.flatMap { $0.components.map { $0.amount.currency } }
        for currency in units.map(\.currency) + moneyCurrencies {
            if let prior = currencyMap[currency.code], prior != currency {
                throw DomainValidationError.currencyMismatch
            }
            currencyMap[currency.code] = currency
        }
    }

    private func requireConsistentExchangeBases() throws {
        var bases: [EntityID<ExchangeRateBasis>: ExchangeRateBasis] = [:]
        let allBases = events.flatMap { $0.content.conversionRates }
        for basis in allBases {
            if let prior = bases.updateValue(basis, forKey: basis.id), prior != basis {
                throw DomainValidationError.duplicateIdentity
            }
        }
    }

    private func requireUniqueBilateralSides() throws {
        var sides = Set<BilateralSideKey>()
        for event in events where event.metadata.state.hasFinancialEffect {
            guard case .bilateralSide(let correlation, let direction) = event.content.annotations.transferTopology
            else { continue }
            guard sides.insert(.init(correlation: correlation, direction: direction)).inserted else {
                throw DomainValidationError.duplicateIdentity
            }
        }
    }

    private func requireUnique<Value: Hashable>(_ values: [Value]) throws {
        guard Set(values).count == values.count else { throw DomainValidationError.duplicateIdentity }
    }
}

extension LedgerBook {
    private func validateBalancedDebtAccounts() throws {
        let unitsByID = Dictionary(units.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let creditAccounts = Set(accounts.filter { $0.type == .credit }.map(\.id))
        for event in events {
            for component in event.components where component.purpose == .debtPrincipal {
                let related = event.movements.filter { $0.component.id == component.id }
                for group in Dictionary(grouping: related, by: { $0.amount.currency }).values {
                    let total = try DomainValidation.total(group.map(\.amount), currency: group[0].amount.currency)
                    guard total.isZero else { continue }
                    let cards = group.filter { movement in
                        guard let unit = unitsByID[movement.accountUnit.id] else { return false }
                        return creditAccounts.contains(unit.account.id)
                    }
                    guard !cards.isEmpty, cards.count < group.count,
                        cards.allSatisfy({ $0.amount.isPositive }) || cards.allSatisfy({ $0.amount.isNegative })
                    else { throw DomainValidationError.invalidValue("balanced debt credit side") }
                }
            }
        }
    }
}

private struct BilateralSideKey: Hashable {
    let correlation: EntityID<TransferCorrelation>
    let direction: TransferDirection
}

extension LedgerBook {
    func validateEventTags() throws {
        let tags = Dictionary(uniqueKeysWithValues: catalog.tags.map { ($0.id, $0) })
        for event in events {
            for link in event.content.tagLinks {
                guard let tag = tags[link.tag.id] else { throw DomainValidationError.missingReference("event tag") }
                if event.metadata.state.hasFinancialEffect, !tag.metadata.state.hasFinancialEffect {
                    throw DomainValidationError.invalidState("removed event tag")
                }
            }
        }
    }
}
