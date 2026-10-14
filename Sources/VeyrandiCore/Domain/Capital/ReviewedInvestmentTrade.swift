public import Foundation

/// Local accounting acceptance only. It grants no exchange or broker execution authority.
public struct ReviewedInvestmentTrade: Hashable, Sendable {
    public let basis: CalculationReadBasis
    public let source: InvestmentHoldingPlan
    public let event: LedgerEvent
    public let movement: AssetMovement
    public let trade: Trade
    public let acquisitionLotID: EntityID<CostLot>
    public let disposalIDs: [EntityID<CostLot>: EntityID<LotDisposal>]
    public let selectedLots: [SpecificLotQuantity]
    public let cutoff: FinancialDate
    public let timeZoneIdentifier: String

    public init(
        basis: CalculationReadBasis, source: InvestmentHoldingPlan, event: LedgerEvent,
        movement: AssetMovement, trade: Trade, acquisitionLotID: EntityID<CostLot>,
        disposalIDs: [EntityID<CostLot>: EntityID<LotDisposal>], selectedLots: [SpecificLotQuantity] = [],
        cutoff: FinancialDate, timeZoneIdentifier: String
    ) throws {
        try source.position.metadata.require(spaceID: basis.spaceID)
        try event.metadata.require(spaceID: basis.spaceID)
        try movement.metadata.require(spaceID: basis.spaceID)
        try trade.metadata.require(spaceID: basis.spaceID)
        guard let zone = TimeZone(identifier: timeZoneIdentifier),
            movement.position.id == source.position.id, trade.position.id == source.position.id,
            movement.definition.cashEvent?.id == event.id, trade.cashEvent.id == event.id,
            trade.terms.date == event.dates.financialDate, movement.definition.date == trade.terms.date,
            trade.terms.quantity == movement.definition.quantity,
            movement.definition.kind == (trade.terms.side == .buy ? .acquisition : .disposal),
            trade.terms.date > source.position.basis.asOf, trade.terms.date <= cutoff
        else { throw DomainValidationError.invalidValue("investment trade review") }
        self.basis = basis; self.source = source; self.event = event; self.movement = movement; self.trade = trade
        self.acquisitionLotID = acquisitionLotID; self.disposalIDs = disposalIDs; self.selectedLots = selectedLots
        self.cutoff = cutoff; self.timeZoneIdentifier = zone.identifier
    }
    public func requireCurrentDay(at instant: Date) throws {
        guard let zone = TimeZone(identifier: timeZoneIdentifier) else {
            throw DomainValidationError.invalidValue("investment financial timezone")
        }
        var calendar = Calendar(identifier: .gregorian); calendar.timeZone = zone
        let parts = calendar.dateComponents([.year, .month, .day], from: instant)
        guard let year = parts.year, let month = parts.month, let day = parts.day,
            try FinancialDate(year: year, month: month, day: day) == cutoff
        else { throw DomainValidationError.invalidState("investment trade review date changed") }
    }
}
