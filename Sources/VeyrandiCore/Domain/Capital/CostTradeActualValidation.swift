enum CostTradeActualValidation {
    static func validate(_ records: CostBasisRecords, cutoff: FinancialDate) throws {
        var used: Set<ScopedReference<EventComponent>> = []
        for trade in records.trades where trade.metadata.state.hasFinancialEffect && trade.terms.date <= cutoff {
            guard let event = records.events.first(where: { $0.id == trade.cashEvent.id }),
                event.metadata.state.hasFinancialEffect, event.dates.financialDate == trade.terms.date
            else {
                throw DomainValidationError.missingReference("trade actual event")
            }
            let selection =
                records.cashSelections.first(where: { $0.trade.id == trade.id })?.components
                ?? event.components.filter { [.assetPrincipal, .fee].contains($0.purpose) }
                .map { ScopedReference(spaceID: event.metadata.spaceID, id: $0.id) }
            var gross = Money(.zero, currency: trade.terms.gross.currency)
            var fees = Money(.zero, currency: gross.currency)
            for reference in selection {
                try reference.require(spaceID: event.metadata.spaceID)
                guard used.insert(reference).inserted,
                    let component = event.components.first(where: { $0.id == reference.id })
                else {
                    throw DomainValidationError.invalidValue("trade actual duplicate or missing component")
                }
                try component.amount.require(currency: gross.currency)
                let movements = event.movements.filter { $0.component.id == reference.id }
                switch component.purpose {
                case .assetPrincipal:
                    let outgoing = trade.terms.side == .buy
                    guard movements.allSatisfy({ $0.amount.isNegative == outgoing }) else {
                        throw DomainValidationError.invalidValue("trade actual direction")
                    }
                    gross = try gross.adding(component.amount)
                case .fee: fees = try fees.adding(component.amount)
                default: throw DomainValidationError.invalidValue("trade cash purpose")
                }
                try CapitalCashLink.requireAccount(
                    movements, account: records.position.account, units: records.accountUnits)
            }
            guard gross == trade.terms.gross, fees == trade.terms.fees else {
                throw DomainValidationError.invalidValue("trade cash total")
            }
        }
    }
}
