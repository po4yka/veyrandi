enum CostBasisHistoryValidation {
    static func validate(_ records: CostBasisRecords, context: FinancialCalculationContext) throws {
        let space = context.basis.spaceID
        try records.position.metadata.require(spaceID: space)
        try records.initialAsset.require(spaceID: space)
        guard records.position.basis.asOf <= context.cutoff else {
            throw DomainValidationError.outOfRange("history opening date")
        }
        try CapitalArithmetic.scoped(records.lots, space: space)
        try CapitalArithmetic.scoped(records.trades, space: space)
        try CapitalArithmetic.scoped(records.disposals, space: space)
        try CapitalArithmetic.scoped(records.events, space: space)
        try CapitalArithmetic.scoped(records.accountUnits, space: space)
        try PlanningValidation.unique(records.events.flatMap { $0.components.map(\.id) })
        try CapitalArithmetic.scoped(records.actions, space: space)
        try PlanningValidation.unique(records.cashSelections.map(\.trade))
        try PlanningValidation.unique(records.corporateLots.map(\.action))
        for selection in records.cashSelections {
            try selection.trade.require(spaceID: space)
            guard records.trades.contains(where: { $0.id == selection.trade.id }) else {
                throw DomainValidationError.missingReference("trade cash selection")
            }
        }
        try validateCorporateLots(records, space: space)
        let position = ScopedReference(spaceID: space, id: records.position.id)
        for lot in records.lots {
            guard lot.position == position else { throw DomainValidationError.missingReference("history lot owner") }
        }
        for trade in records.trades {
            guard trade.position == position else {
                throw DomainValidationError.missingReference("history trade owner")
            }
        }
        try validateActions(records, cutoff: context.cutoff)
        try validateDisposals(records, cutoff: context.cutoff)
        try validateAcquisitions(records, cutoff: context.cutoff)
        try CostTradeActualValidation.validate(records, cutoff: context.cutoff)
    }

    private static func validateCorporateLots(_ records: CostBasisRecords, space: SpaceID) throws {
        for adjustment in records.corporateLots {
            try adjustment.action.require(spaceID: space)
            guard let action = records.actions.first(where: { $0.id == adjustment.action.id }) else {
                throw DomainValidationError.missingReference("corporate lot selection")
            }
            switch action.kind {
            case .conversion, .quantityAdjustment: break
            case .split, .distribution:
                throw DomainValidationError.invalidValue("reviewed lots need a conversion or adjustment")
            }
        }
    }

    /// Effective actions up to the cutoff follow the conversion chain that starts at the initial asset, in date
    /// order, so an action of any other asset fails. Every action of one date belongs to the asset held at the start
    /// of that date, so the record IDs do not matter. Quantity-changing actions do not commute, so one position has
    /// at most one of them per date.
    private static func validateActions(_ records: CostBasisRecords, cutoff: FinancialDate) throws {
        let position = ScopedReference(spaceID: records.position.metadata.spaceID, id: records.position.id)
        let byDate = Dictionary(
            grouping: records.actions.filter {
                $0.metadata.state.hasFinancialEffect && $0.date <= cutoff && $0.applies(to: position)
            }, by: \.date)
        var asset = records.initialAsset
        for date in byDate.keys.sorted() {
            let actions = byDate[date] ?? []
            guard actions.allSatisfy({ $0.asset == asset }) else {
                throw DomainValidationError.invalidValue("unrelated corporate action")
            }
            guard actions.filter(\.kind.changesQuantity).count <= 1 else {
                throw DomainValidationError.invalidValue("same-day corporate actions")
            }
            for case .conversion(let target, _) in actions.map(\.kind) { asset = target }
        }
    }

    /// Links and scope are checked for every record. Lifecycle and date rules apply only to records up to the
    /// cutoff, so a later record that is still incomplete does not fail an earlier calculation.
    private static func validateDisposals(_ records: CostBasisRecords, cutoff: FinancialDate) throws {
        for disposal in records.disposals {
            guard let lot = records.lots.first(where: { $0.id == disposal.lot.id }),
                let trade = records.trades.first(where: { $0.id == disposal.trade.id }), trade.terms.side == .sell
            else {
                throw DomainValidationError.missingReference("history disposal links")
            }
            if disposal.metadata.state.hasFinancialEffect, trade.terms.date <= cutoff {
                guard lot.metadata.state.hasFinancialEffect, trade.metadata.state.hasFinancialEffect,
                    lot.basis.acquired <= trade.terms.date
                else {
                    throw DomainValidationError.invalidValue("history disposal lifecycle or date")
                }
            }
        }
    }

    private static func validateAcquisitions(_ records: CostBasisRecords, cutoff: FinancialDate) throws {
        for (lotID, reference) in records.acquisitionTrades {
            try reference.require(spaceID: records.position.metadata.spaceID)
            guard let lot = records.lots.first(where: { $0.id == lotID }),
                let trade = records.trades.first(where: { $0.id == reference.id }), trade.terms.side == .buy,
                lot.basis.acquired == trade.terms.date
            else {
                throw DomainValidationError.invalidValue("history acquisition links")
            }
        }
        let acquired = records.lots.filter {
            $0.metadata.state.hasFinancialEffect && $0.basis.acquired > records.position.basis.asOf
                && $0.basis.acquired <= cutoff
        }
        for lot in acquired {
            guard records.acquisitionTrades[lot.id] != nil else {
                throw DomainValidationError.missingReference("lot acquisition trade")
            }
        }
        for lot in acquired {
            guard let reference = records.acquisitionTrades[lot.id],
                let trade = records.trades.first(where: { $0.id == reference.id }),
                trade.metadata.state.hasFinancialEffect
            else {
                throw DomainValidationError.invalidValue("lot of a trashed acquisition trade")
            }
        }
        for trade in records.trades
        where trade.metadata.state.hasFinancialEffect && trade.terms.side == .buy && trade.terms.date <= cutoff {
            let lots = records.lots.filter {
                $0.metadata.state.hasFinancialEffect && records.acquisitionTrades[$0.id]?.id == trade.id
            }
            let quantity = try lots.reduce(ExactDecimal.zero) { try $0.adding($1.basis.quantity) }
            guard quantity == trade.terms.quantity else {
                throw DomainValidationError.invalidValue("acquisition lot quantity")
            }
            let known = lots.compactMap(\.basis.cost)
            if !known.isEmpty {
                let costs = try PlanningValidation.total(known, currency: trade.terms.gross.currency)
                let remainder = try trade.terms.gross.adding(trade.terms.fees).subtracting(costs)
                guard known.count == lots.count ? remainder.isZero : !remainder.isNegative else {
                    throw DomainValidationError.invalidValue("acquisition fee basis")
                }
            }
        }
    }
}
