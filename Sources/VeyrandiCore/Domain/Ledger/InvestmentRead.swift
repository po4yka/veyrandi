public struct InvestmentRead: Sendable {
    let basis: CalculationReadBasis
    let accounts: [Account]
    let units: [AccountUnit]
    let holdings: [InvestmentHoldingPlan]
    let assets: [InvestmentAsset]
    let rows: LedgerPages<LedgerEvent>
    let positions: LedgerPositions<EntityID<LedgerEvent>>

    var events: [LedgerEvent] { rows.array }
    var spaceID: SpaceID { basis.spaceID }

    func event(id: EntityID<LedgerEvent>) -> LedgerEvent? {
        positions[id].map { rows[$0] }
    }
}

extension FinancialEngineRead {
    public var investments: InvestmentRead {
        .init(
            basis: basis, accounts: ledger.accounts, units: ledger.units, holdings: ledger.capital.holdings,
            assets: ledger.capital.assets, rows: ledger.eventRows, positions: ledger.index.events)
    }
}
