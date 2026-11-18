public import Foundation

/// A local correction that removes one accepted trade. It grants no exchange or broker execution authority.
public struct ReviewedInvestmentReversal: Hashable, Sendable {
    public let basis: CalculationReadBasis
    public let source: InvestmentHoldingPlan
    public let trade: EntityID<Trade>
    public let reason: String
    public let cutoff: FinancialDate
    public let timeZoneIdentifier: String

    /// The reason is trimmed and keeps 1 to 200 characters. The trade must be part of the source history.
    public init(
        basis: CalculationReadBasis, source: InvestmentHoldingPlan, trade: EntityID<Trade>, reason: String,
        cutoff: FinancialDate, timeZoneIdentifier: String
    ) throws {
        try source.position.metadata.require(spaceID: basis.spaceID)
        let trimmed = reason.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (1...200).contains(trimmed.count) else {
            throw DomainValidationError.invalidValue("investment reversal reason")
        }
        guard let zone = DomainTimeZone.zone(for: timeZoneIdentifier) else {
            throw DomainValidationError.invalidValue("investment financial timezone")
        }
        guard source.records.trades.contains(where: { $0.id == trade }) else {
            throw DomainValidationError.investmentTradeUnavailable
        }
        self.basis = basis; self.source = source; self.trade = trade; self.reason = trimmed
        self.cutoff = cutoff; self.timeZoneIdentifier = zone.identifier
    }

    public func requireCurrentDay(at instant: Date) throws {
        guard let today = try DomainTimeZone.day(of: instant, in: timeZoneIdentifier) else {
            throw DomainValidationError.invalidValue("investment financial timezone")
        }
        guard today == cutoff else {
            throw DomainValidationError.invalidState("investment reversal review date changed")
        }
    }
}

extension DomainValidationError {
    /// The trade is missing or already reversed.
    public static let investmentTradeUnavailable = invalidState("investment trade unavailable")
    /// A later effective record depends on the trade, or the holding without the trade is invalid.
    public static let investmentReversalBlocked = invalidState("investment reversal blocked by later history")
}

/// The holding and cash read with the trade, its asset movement, its lot or disposals, and its cash event removed.
public struct InvestmentReversalProjection: Hashable, Sendable {
    public let trade: Trade
    /// The cash event as the accepted read holds it.
    public let event: LedgerEvent
    /// The cash event in Trash.
    public let removedEvent: LedgerEvent
    public let before: InvestmentEvaluation
    public let after: InvestmentEvaluation
    public let holding: InvestmentHoldingPlan
    public let beforeBalances: [LedgerUnitBalance]
    public let balances: [LedgerUnitBalance]

    /// Applies the reversal to a copy of the accepted book, so the preview reads exactly what the command keeps.
    public static func evaluate(
        _ review: ReviewedInvestmentReversal, read: FinancialEngineRead, at instant: Date
    ) throws -> Self {
        let book = read.ledger
        let removal = try InvestmentReversalHistory.removal(review, book: book, at: instant)
        let space = book.spaceID
        let candidate: LedgerBook
        let after: InvestmentEvaluation
        do {
            let preview = try LedgerCommand(
                identity: .init(
                    payloadDigest: "investment reversal preview",
                    expectedRevisions: [
                        .init(
                            target: .assetPosition(.init(spaceID: space, id: review.source.position.id)),
                            revision: review.source.position.metadata.revision),
                        .init(
                            target: .event(.init(spaceID: space, id: removal.event.id)),
                            revision: removal.event.metadata.revision),
                    ]),
                operations: [.reviewedInvestmentReversal(review)], authorDeviceID: UUID(), detailedHistory: true,
                reason: review.reason)
            candidate = try book.applying(preview, at: instant).book
            let basis = try CalculationReadBasis(
                spaceID: space, principal: read.basis.principal, storeID: read.basis.storeID,
                storeGeneration: candidate.generation, accessRevision: read.basis.accessRevision)
            guard let holding = candidate.capital.holdings.first(where: { $0.position.id == review.source.position.id })
            else { throw DomainValidationError.missingReference("reversed holding") }
            after = try InvestmentEngine.evaluate(
                holding, read: .init(ledger: candidate, basis: basis), cutoff: review.cutoff, at: instant)
        } catch let error as DomainValidationError where error == .investmentTradeUnavailable {
            throw error
        } catch {
            throw DomainValidationError.investmentReversalBlocked
        }
        guard after.holding.value != nil else { throw DomainValidationError.investmentReversalBlocked }
        let before = try InvestmentEngine.evaluate(review.source, read: read, cutoff: review.cutoff, at: instant)
        return .init(
            trade: removal.trade, event: removal.event, removedEvent: removal.removedEvent, before: before,
            after: after, holding: removal.holding, beforeBalances: try book.balances(asOf: review.cutoff),
            balances: try candidate.balances(asOf: review.cutoff))
    }
}

struct InvestmentReversalRemoval {
    let trade: Trade
    let event: LedgerEvent
    let removedEvent: LedgerEvent
    let holding: InvestmentHoldingPlan
}

enum InvestmentReversalHistory {
    /// Checks that the review is current and the trade is effective, then builds the removed records.
    static func removal(
        _ review: ReviewedInvestmentReversal, book: LedgerBook, at instant: Date
    ) throws -> InvestmentReversalRemoval {
        guard book.capital.holdings.contains(review.source), review.source.position.metadata.state.isActive,
            book.capital.assets.contains(where: {
                $0.asset.id == review.source.position.asset.id && $0.asset.metadata.state.isActive
            })
        else { throw DomainValidationError.conflict }
        guard let trade = review.source.records.trades.first(where: { $0.id == review.trade }),
            trade.metadata.state.hasFinancialEffect,
            let event = book.events.first(where: { $0.id == trade.cashEvent.id }),
            event.metadata.state.hasFinancialEffect, !event.isBilateralSide
        else { throw DomainValidationError.investmentTradeUnavailable }
        guard let asset = book.capital.assets.first(where: { $0.asset.id == review.source.position.asset.id }) else {
            throw DomainValidationError.conflict
        }
        let work = LedgerCommandWorkingRead(book: book)
        let removed = LifecycleState.trashed(removedAt: instant)
        // Without the trade, a later sale can have another average cost, so every sale cost is replayed.
        let holding = try InvestmentMovementCosts.rebuilt(
            remove(trade, from: review.source) {
                try work.rebasedMetadata($0, previous: $0, at: instant, state: removed)
            }, asset: asset, assets: book.capital.assets, blocked: .investmentReversalBlocked)
        let removedEvent = try work.rebasedEvent(event, previous: event, at: instant, state: removed)
        return .init(trade: trade, event: event, removedEvent: removedEvent, holding: holding)
    }

    /// Marks the trade, its asset movement, and its lot or disposals with the removed metadata, and drops the cost of
    /// the removed movement. A bought lot that a later effective disposal uses blocks the reversal.
    static func remove(
        _ trade: Trade, from source: InvestmentHoldingPlan, removed: (RecordMetadata) throws -> RecordMetadata
    ) throws -> InvestmentHoldingPlan {
        let records = source.records
        let lots = Set(records.acquisitionTrades.filter { $0.value.id == trade.id }.keys)
        let movements = records.movements.filter {
            $0.metadata.state.hasFinancialEffect && $0.definition.cashEvent?.id == trade.cashEvent.id
        }
        guard movements.count == 1 else { throw DomainValidationError.investmentTradeUnavailable }
        let usesBoughtLot = records.disposals.contains {
            $0.metadata.state.hasFinancialEffect && lots.contains($0.lot.id) && $0.trade.id != trade.id
        }
        guard !usesBoughtLot else { throw DomainValidationError.investmentReversalBlocked }
        let movementIDs = Set(movements.map(\.id))
        let next = InvestmentHoldingRecords(
            movements: try records.movements.map { value in
                guard movementIDs.contains(value.id) else { return value }
                return try AssetMovement(
                    id: value.id, metadata: removed(value.metadata), position: value.position,
                    definition: value.definition)
            },
            lots: try records.lots.map { value in
                guard lots.contains(value.id), value.metadata.state.hasFinancialEffect else { return value }
                return try CostLot(
                    id: value.id, metadata: removed(value.metadata), position: value.position, basis: value.basis)
            },
            trades: try records.trades.map { value in
                guard value.id == trade.id else { return value }
                return try Trade(
                    id: value.id, metadata: removed(value.metadata), position: value.position,
                    cashEvent: value.cashEvent, terms: value.terms)
            },
            disposals: try records.disposals.map { value in
                guard value.trade.id == trade.id, value.metadata.state.hasFinancialEffect else { return value }
                return try LotDisposal(
                    id: value.id, metadata: removed(value.metadata), lot: value.lot, trade: value.trade,
                    quantity: value.quantity)
            },
            acquisitionTrades: records.acquisitionTrades, cashSelections: records.cashSelections,
            corporateLots: records.corporateLots,
            // A movement cost is a side input of an effective movement only.
            movementCosts: records.movementCosts.filter { !movementIDs.contains($0.key) },
            basisTreatments: records.basisTreatments, adjustmentCosts: records.adjustmentCosts)
        return try .init(position: source.position, costCurrency: source.costCurrency, records: next)
    }
}

extension LedgerBook {
    /// A reversal creates the trash group of its command, and its command keeps the reviewed reason in detail.
    func requireInvestmentReversalAlone(_ command: LedgerCommand) throws {
        for case .reviewedInvestmentReversal(let review) in command.operations {
            guard command.operations.count == 1, command.detailedHistory, command.reason == review.reason else {
                throw DomainValidationError.invalidValue("investment reversal requires separate review")
            }
        }
    }
}
