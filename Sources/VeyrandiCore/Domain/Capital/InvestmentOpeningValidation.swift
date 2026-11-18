enum InvestmentOpeningValidation {
    static func requireCurrent(_ review: ReviewedInvestmentOpening, read: FinancialEngineRead) throws {
        guard read.basis == review.basis, read.ledger.capital.holdings.contains(review.source),
            review.source.position.metadata.state.isActive,
            let asset = read.ledger.capital.assets.first(where: { $0.asset.id == review.source.position.asset.id }),
            asset.asset.metadata.state.isActive
        else { throw DomainValidationError.conflict }
        if let account = review.account {
            guard read.ledger.accounts.contains(where: { $0.id == account.id && $0.metadata.state.isActive }) else {
                throw DomainValidationError.invalidState("investment account unavailable")
            }
        }
        try asset.asset.definition.requireQuantity(review.opening.quantity)
        try requireOpeningOnly(review.source.records)
        guard
            !asset.actions.contains(where: {
                $0.metadata.state.hasFinancialEffect
                    && $0.applies(to: .init(spaceID: review.basis.spaceID, id: review.source.position.id))
            })
        else {
            throw DomainValidationError.invalidState("investment opening has corporate history")
        }
        if let lot = review.source.records.openingLot {
            guard lot.id == review.openingLotID else {
                throw DomainValidationError.invalidValue("investment opening lot identity")
            }
        }
    }
    /// Reversed trades and reversed corporate actions stay as removed history, so only effective records block an
    /// opening change. A lot that a reversed correction added is removed history too.
    private static func requireOpeningOnly(_ history: InvestmentHoldingRecords) throws {
        let removed: (RecordMetadata) -> Bool = { !$0.state.hasFinancialEffect }
        guard history.lots.filter({ history.acquisitionTrades[$0.id] == nil && !removed($0.metadata) }).count <= 1,
            history.lots.allSatisfy({ history.acquisitionTrades[$0.id] == nil || removed($0.metadata) }),
            history.movements.allSatisfy({ removed($0.metadata) }), history.trades.allSatisfy({ removed($0.metadata) }),
            history.disposals.allSatisfy({ removed($0.metadata) }), history.corporateLots.isEmpty,
            history.basisTreatments.isEmpty, history.adjustmentCosts.isEmpty
        else { throw DomainValidationError.invalidState("investment opening has retained history") }
    }
}
