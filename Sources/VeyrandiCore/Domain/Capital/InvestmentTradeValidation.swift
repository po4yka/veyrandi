enum InvestmentTradeValidation {
    static func requireCurrent(_ review: ReviewedInvestmentTrade, read: FinancialEngineRead) throws {
        guard read.basis == review.basis, read.ledger.capital.holdings.contains(review.source),
            review.source.position.metadata.state.isActive,
            read.ledger.capital.assets.contains(where: {
                $0.asset.id == review.source.position.asset.id && $0.asset.metadata.state.isActive
            }),
            review.event.metadata.state.isActive, review.trade.metadata.state.isActive,
            review.movement.metadata.state.isActive,
            !read.ledger.events.contains(where: { $0.id == review.event.id }), !review.event.isBilateralSide,
            !read.ledger.capital.holdings.flatMap(\.records.movements).contains(where: { $0.id == review.movement.id }),
            !read.ledger.capital.holdings.flatMap(\.records.trades).contains(where: { $0.id == review.trade.id })
        else { throw DomainValidationError.conflict }
        guard review.source.costCurrency == review.trade.terms.gross.currency else {
            throw DomainValidationError.currencyMismatch
        }
        guard review.trade.terms.side == .sell || review.selectedLots.isEmpty,
            review.source.position.basis.costPolicy == .selectedLots || review.selectedLots.isEmpty
        else { throw DomainValidationError.invalidValue("unused investment lot selection") }
        try requireCash(review, book: read.ledger)
    }
    private static func requireCash(_ review: ReviewedInvestmentTrade, book: LedgerBook) throws {
        var gross = Money(.zero, currency: review.trade.terms.gross.currency)
        var fees = Money(.zero, currency: gross.currency)
        guard review.event.content.classifications.isEmpty, !review.event.components.isEmpty else {
            throw DomainValidationError.invalidValue("investment unrelated classification")
        }
        var selectedUnit: EntityID<AccountUnit>?
        for component in review.event.components {
            let movements = review.event.movements.filter { $0.component.id == component.id }
            guard movements.count == 1, let movement = movements.first,
                let unit = book.units.first(where: { $0.id == movement.accountUnit.id }), unit.metadata.state.isActive,
                unit.currency == gross.currency,
                book.accounts.contains(where: { $0.id == unit.account.id && $0.metadata.state.isActive }),
                review.source.position.account == nil || review.source.position.account == unit.account
            else { throw DomainValidationError.invalidState("investment cash unit unavailable") }
            if let selectedUnit, selectedUnit != unit.id {
                throw DomainValidationError.invalidValue("investment cash units")
            }
            selectedUnit = unit.id
            try component.amount.require(currency: gross.currency)
            switch component.purpose {
            case .assetPrincipal:
                gross = try gross.adding(component.amount)
                guard
                    movement.amount
                        == (review.trade.terms.side == .buy ? try component.amount.negated() : component.amount)
                else {
                    throw DomainValidationError.invalidValue("investment principal direction")
                }
            case .fee:
                fees = try fees.adding(component.amount)
                guard movement.amount == (try component.amount.negated()) else {
                    throw DomainValidationError.invalidValue("investment fee direction")
                }
            default: throw DomainValidationError.invalidValue("investment unrelated component")
            }
        }
        guard gross == review.trade.terms.gross, fees == review.trade.terms.fees else {
            throw DomainValidationError.invalidValue("investment cash total")
        }
    }
}
