import VeyrandiCore

/// Lots and sell trades for the disposal tests. Lots are built through the inventory so costs stay exact.
struct CostDisposalFixture {
    let metadata: RecordMetadata
    let reference: ScopedReference<AssetPosition>

    init() throws {
        metadata = try RecordMetadata(spaceID: SpaceID())
        reference = ScopedReference(spaceID: metadata.spaceID, id: try CapitalCalculationFixture.position(metadata).id)
    }

    func lot(
        day: Int, quantity: String, cost: String?, id: EntityID<CostLot> = EntityID()
    ) throws -> CostLot {
        try CostLot(
            id: id, metadata: metadata, position: reference,
            basis: LotBasis(
                acquired: CapitalCalculationFixture.date(day), quantity: ExactDecimal(quantity),
                cost: cost.map { try Money($0, currency: .usd) }))
    }

    func inventory(_ lots: [CostLot]) throws -> CostBasisInventory {
        try CostBasisEngine.inventory(position: reference, currency: .usd, lots: lots)
    }

    func sell(quantity: String, gross: String, fees: String = "0", day: Int = 10) throws -> Trade {
        try Trade(
            metadata: metadata, position: reference,
            cashEvent: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            terms: TradeTerms(
                side: .sell, quantity: ExactDecimal(quantity), gross: Money(gross, currency: .usd),
                fees: Money(fees, currency: .usd), date: CapitalCalculationFixture.date(day)))
    }

    func selection(_ lot: CostLot, _ quantity: String) throws -> SpecificLotQuantity {
        try SpecificLotQuantity(
            lot: ScopedReference(spaceID: metadata.spaceID, id: lot.id), quantity: ExactDecimal(quantity))
    }

    static func money(_ amount: String) throws -> ExactQuantity {
        try MoneyCalculations.quantity(Money(amount, currency: .usd))
    }
}
