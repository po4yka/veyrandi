import Foundation
import VeyrandiCore

/// A position anchored on 2026-01-01 and builders for the lots, trades and cash events of its history.
struct HistoryScenario {
    let metadata: RecordMetadata
    let position: AssetPosition
    let reference: ScopedReference<AssetPosition>

    init(
        quantity: String = "0", cost: String? = nil, policy: CostBasisPolicy = .fifo,
        asset: EntityID<Asset> = EntityID()
    ) throws {
        metadata = try RecordMetadata(spaceID: SpaceID())
        position = try AssetPosition(
            metadata: metadata, asset: ScopedReference(spaceID: metadata.spaceID, id: asset),
            basis: PositionBasis(
                quantity: ExactDecimal(quantity), cost: cost.map { try Money($0, currency: .usd) },
                asOf: CapitalCalculationFixture.date(), costPolicy: policy))
        reference = ScopedReference(spaceID: metadata.spaceID, id: position.id)
    }

    static func uuid(_ number: Int) -> UUID {
        UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", number)) ?? UUID()
    }

    func trashed() throws -> RecordMetadata {
        try RecordMetadata(
            spaceID: metadata.spaceID, createdAt: Date(timeIntervalSince1970: 0),
            state: .trashed(removedAt: Date(timeIntervalSince1970: 10)))
    }

    /// An opening or acquired lot. The cost is in `currency`; nil means an unknown cost.
    func lot(
        day: Int = 1, month: Int = 1, on date: FinancialDate? = nil, quantity: String, cost: String?,
        currency: Currency = .usd, id: EntityID<CostLot> = EntityID(), metadata override: RecordMetadata? = nil
    ) throws -> CostLot {
        try CostLot(
            id: id, metadata: override ?? metadata, position: reference,
            basis: LotBasis(
                acquired: date ?? CapitalCalculationFixture.date(day, month: month),
                quantity: ExactDecimal(quantity), cost: cost.map { try Money($0, currency: currency) }))
    }

    /// A trade with its cash event. A buy moves the cash out, a sell moves it in.
    func trade(
        _ side: TradeSide, quantity: String, gross: String, fees: String = "0", day: Int = 1, month: Int = 1,
        on suppliedDate: FinancialDate? = nil, id: EntityID<Trade> = EntityID(),
        metadata override: RecordMetadata? = nil
    ) throws -> (trade: Trade, event: LedgerEvent) {
        let date = try suppliedDate ?? CapitalCalculationFixture.date(day, month: month)
        let event = try CapitalCalculationFixture.assetEvent(
            metadata, gross: gross, fees: fees, on: date, outgoing: side == .buy)
        let trade = try Trade(
            id: id, metadata: override ?? metadata, position: reference,
            cashEvent: ScopedReference(spaceID: metadata.spaceID, id: event.id),
            terms: TradeTerms(
                side: side, quantity: ExactDecimal(quantity), gross: Money(gross, currency: .usd),
                fees: Money(fees, currency: .usd), date: date))
        return (trade, event)
    }

    func disposal(
        lot: CostLot, trade: Trade, quantity: String
    ) throws -> LotDisposal {
        try LotDisposal(
            metadata: metadata, lot: ScopedReference(spaceID: metadata.spaceID, id: lot.id),
            trade: ScopedReference(spaceID: metadata.spaceID, id: trade.id), quantity: ExactDecimal(quantity))
    }

    func action(
        _ kind: CorporateActionKind, day: Int, asset: ScopedReference<Asset>? = nil,
        id: EntityID<CorporateAction> = EntityID(), metadata override: RecordMetadata? = nil
    ) throws -> CorporateAction {
        try CorporateAction(
            id: id, metadata: override ?? metadata, asset: asset ?? position.asset,
            date: CapitalCalculationFixture.date(day), kind: kind)
    }

    func evaluate(
        _ records: CostBasisRecords, cutoffDay: Int = 28, cutoffMonth: Int = 1, year: Int = 2026
    ) throws -> FinancialCalculationResult<CostBasisHistory> {
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date(cutoffDay, month: cutoffMonth, year: year))
        return try CostBasisEngine.evaluate(records, context: context, currentBasis: context.basis)
    }
}
