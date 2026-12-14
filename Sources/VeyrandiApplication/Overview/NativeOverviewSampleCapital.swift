import Foundation
import VeyrandiCore

extension NativeOverviewSampleLedger {
    func capitalOperations() throws -> [LedgerCommandOperation] {
        let debt = try Debt(
            id: .init(id(40)), metadata: metadata,
            definition: .init(
                name: dataset.name("Personal loan"), direction: .owed, principal: Money("1920", currency: .eur)))
        let debtPlan = try DebtPlan(
            debt: debt, opened: date(4, 1), policy: .init(accrual: .interestFree),
            repayment: .init(minimum: Money("250", currency: .eur)))
        let asset = try Asset(
            id: .init(id(41)), metadata: metadata,
            definition: .init(
                name: dataset.name("Global equity index fund"), kind: .fund, unitName: dataset.name("Fund unit"),
                quantityPrecision: 0))
        let assetReference = ScopedReference<Asset>(spaceID: dataset.scope.spaceID, id: asset.id)
        let oldQuote = try PriceObservation(
            id: .init(id(42)), metadata: metadata, asset: assetReference,
            basis: .init(
                unitPrice: Money("1080", currency: .eur), financialDate: date(8, 31),
                observedAt: dataset.referenceInstant.addingTimeInterval(-24 * 86400), origin: .manual))
        let quote = try PriceObservation(
            id: .init(id(43)), metadata: metadata, asset: assetReference,
            basis: .init(
                unitPrice: Money("1124", currency: .eur), financialDate: dataset.referenceDate,
                observedAt: dataset.referenceInstant, origin: .manual))
        let investment = try InvestmentAsset(
            asset: asset, quotes: [oldQuote, quote],
            selectedQuote: .init(spaceID: dataset.scope.spaceID, id: quote.id))
        let position = try AssetPosition(
            id: .init(id(44)), metadata: metadata, asset: assetReference,
            basis: .init(quantity: .one, cost: Money("1080", currency: .eur), asOf: date(4, 1)))
        let lot = try CostLot(
            id: .init(id(45)), metadata: metadata, position: .init(spaceID: dataset.scope.spaceID, id: position.id),
            basis: .init(acquired: date(4, 1), quantity: .one, cost: Money("1080", currency: .eur)))
        let holding = try InvestmentHoldingPlan(position: position, costCurrency: .eur, records: .init(lots: [lot]))
        return [.debt(debtPlan), .investmentAsset(investment), .investmentHolding(holding)]
    }
}
