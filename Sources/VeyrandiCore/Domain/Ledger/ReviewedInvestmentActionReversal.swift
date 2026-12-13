public import Foundation

public struct ReviewedInvestmentActionReversal: Hashable, Sendable {
    public let basis: CalculationReadBasis
    public let source: InvestmentHoldingPlan
    public let action: EntityID<CorporateAction>
    public let reason: String
    public let cutoff: FinancialDate
    public let timeZoneIdentifier: String

    public init(
        basis: CalculationReadBasis, source: InvestmentHoldingPlan, action: EntityID<CorporateAction>, reason: String,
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
        self.basis = basis; self.source = source; self.action = action; self.reason = trimmed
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
    public static let investmentActionUnavailable = invalidState("investment action unavailable")
}

public struct InvestmentActionReversalProjection: Hashable, Sendable {
    public let action: CorporateAction
    public let event: LedgerEvent?
    public let before: InvestmentEvaluation
    public let after: InvestmentEvaluation
    public let beforeBalances: [LedgerUnitBalance]
    public let balances: [LedgerUnitBalance]

    public static func evaluate(
        _ review: ReviewedInvestmentActionReversal, read: FinancialEngineRead, at instant: Date
    ) throws -> Self {
        let book = read.ledger
        let removal = try InvestmentActionReversalHistory.removal(review, book: read.investments, at: instant)
        let space = book.spaceID
        let candidate: LedgerBook
        let after: InvestmentEvaluation
        do {
            let preview = try LedgerCommand(
                identity: .init(
                    payloadDigest: "investment action reversal preview",
                    expectedRevisions: removal.expectedRevisions(space: space)),
                operations: [.reviewedInvestmentActionReversal(review)], authorDeviceID: UUID(),
                detailedHistory: true, reason: review.reason)
            candidate = try book.applying(preview, at: instant).book
            let basis = try CalculationReadBasis(
                spaceID: space, principal: read.basis.principal, storeID: read.basis.storeID,
                storeGeneration: candidate.generation, accessRevision: read.basis.accessRevision)
            guard let holding = candidate.capital.holdings.first(where: { $0.position.id == review.source.position.id })
            else { throw DomainValidationError.missingReference("reversed holding") }
            after = try InvestmentEngine.evaluate(
                holding, read: FinancialEngineRead(ledger: candidate, basis: basis).investments, cutoff: review.cutoff,
                at: instant)
        } catch let error as DomainValidationError where error == .investmentActionUnavailable {
            throw error
        } catch {
            throw DomainValidationError.investmentReversalBlocked
        }
        guard after.holding.value != nil else { throw DomainValidationError.investmentReversalBlocked }
        let before = try InvestmentEngine.evaluate(
            review.source, read: read.investments, cutoff: review.cutoff, at: instant)
        return .init(
            action: removal.action, event: removal.event, before: before, after: after,
            beforeBalances: try book.balances(asOf: review.cutoff),
            balances: try candidate.balances(asOf: review.cutoff))
    }
}

struct InvestmentActionReversalRemoval {
    let action: CorporateAction
    let asset: InvestmentAsset
    let holding: InvestmentHoldingPlan
    let event: LedgerEvent?
    let removedEvent: LedgerEvent?

    func expectedRevisions(space: SpaceID) -> [ExpectedLedgerRevision] {
        [
            .init(
                target: .assetPosition(.init(spaceID: space, id: holding.position.id)),
                revision: holding.position.metadata.revision),
            .init(target: .asset(.init(spaceID: space, id: asset.asset.id)), revision: asset.asset.metadata.revision),
        ]
            + (event.map { [.init(target: .event(.init(spaceID: space, id: $0.id)), revision: $0.metadata.revision)] }
                ?? [])
    }
}

enum InvestmentActionReversalHistory {
    static func removal(
        _ review: ReviewedInvestmentActionReversal, book: InvestmentRead, at instant: Date
    ) throws -> InvestmentActionReversalRemoval {
        let source = review.source
        guard book.holdings.contains(source), source.position.metadata.state.isActive,
            let asset = book.assets.first(where: {
                $0.asset.id == source.position.asset.id && $0.asset.metadata.state.isActive
            })
        else { throw DomainValidationError.conflict }
        let position = ScopedReference<AssetPosition>(spaceID: book.spaceID, id: source.position.id)
        guard let action = asset.actions.first(where: { $0.id == review.action }),
            action.metadata.state.hasFinancialEffect, action.applies(to: position), action.kind.isReversible
        else { throw DomainValidationError.investmentActionUnavailable }
        try requireNoLaterHistory(action, asset: asset, book: book)
        let work = LedgerRevisionRules(spaceID: book.spaceID, units: book.units, agentCommand: false)
        let removed = LifecycleState.trashed(removedAt: instant)
        let removedAction = try CorporateAction(
            id: action.id,
            metadata: work.rebasedMetadata(action.metadata, previous: action.metadata, at: instant, state: removed),
            asset: action.asset, date: action.date, kind: action.kind)
        let nextAsset = try asset.replacing(actions: asset.actions.map { $0.id == action.id ? removedAction : $0 })
        let records = source.records
        let addedLots = Set(records.corporateLots.filter { $0.action.id == action.id }.compactMap(\.addedLot))
        var adjustments = records.adjustmentCosts
        var treatments = records.basisTreatments
        adjustments[action.id] = nil
        treatments[action.id] = nil
        let next = InvestmentHoldingRecords(
            movements: records.movements,
            lots: try records.lots.map { lot in
                guard addedLots.contains(lot.id), lot.metadata.state.hasFinancialEffect else { return lot }
                return try CostLot(
                    id: lot.id,
                    metadata: work.rebasedMetadata(lot.metadata, previous: lot.metadata, at: instant, state: removed),
                    position: lot.position, basis: lot.basis)
            },
            trades: records.trades, disposals: records.disposals, acquisitionTrades: records.acquisitionTrades,
            cashSelections: records.cashSelections,
            corporateLots: records.corporateLots.filter { $0.action.id != action.id },
            movementCosts: records.movementCosts, basisTreatments: treatments, adjustmentCosts: adjustments)
        let holding = try InvestmentHoldingPlan(
            position: source.position, costCurrency: source.costCurrency, records: next)
        guard case .positionDistribution(_, _, let cash) = action.kind else {
            return .init(action: action, asset: nextAsset, holding: holding, event: nil, removedEvent: nil)
        }
        guard let event = book.event(id: cash.id), event.metadata.state.hasFinancialEffect,
            !event.isBilateralSide
        else { throw DomainValidationError.investmentActionUnavailable }
        let removedEvent = try work.rebasedEvent(event, previous: event, at: instant, state: removed)
        return .init(action: action, asset: nextAsset, holding: holding, event: event, removedEvent: removedEvent)
    }

    private static func requireNoLaterHistory(
        _ action: CorporateAction, asset: InvestmentAsset, book: InvestmentRead
    ) throws {
        let affected = book.holdings.filter { plan in
            plan.position.asset.id == asset.asset.id && plan.position.metadata.state.hasFinancialEffect
                && plan.position.basis.asOf < action.date
                && action.applies(to: .init(spaceID: book.spaceID, id: plan.position.id))
        }
        for plan in affected {
            let position = ScopedReference<AssetPosition>(spaceID: book.spaceID, id: plan.position.id)
            let laterTrade = plan.records.trades.contains {
                $0.metadata.state.hasFinancialEffect && $0.terms.date >= action.date
            }
            let laterMovement = plan.records.movements.contains {
                $0.metadata.state.hasFinancialEffect && $0.definition.date >= action.date
            }
            let laterAction = asset.actions.contains {
                $0.id != action.id && $0.metadata.state.hasFinancialEffect && $0.date >= action.date
                    && $0.applies(to: position)
            }
            guard !laterTrade, !laterMovement, !laterAction else {
                throw DomainValidationError.investmentReversalBlocked
            }
        }
    }
}

extension CorporateActionKind {
    public var isReversible: Bool {
        switch self {
        case .split, .quantityAdjustment, .positionDistribution: true
        case .distribution, .conversion: false
        }
    }
}

extension LedgerBook {
    func distributionCash(of review: ReviewedInvestmentActionReversal) -> EntityID<LedgerEvent>? {
        let action = capital.assets.lazy.flatMap(\.actions).first { $0.id == review.action }
        guard case .positionDistribution(_, _, let cash) = action?.kind else { return nil }
        return cash.id
    }

    func reversedCash(_ operation: LedgerCommandOperation) -> EntityID<LedgerEvent>? {
        switch operation {
        case .reviewedInvestmentReversal(let review):
            review.source.records.trades.first { $0.id == review.trade }?.cashEvent.id
        case .reviewedInvestmentActionReversal(let review): distributionCash(of: review)
        default: nil
        }
    }

    func actionReversalTargets(_ review: ReviewedInvestmentActionReversal) -> [LedgerEntityReference] {
        let position = LedgerEntityReference.assetPosition(.init(spaceID: spaceID, id: review.source.position.id))
        let asset = LedgerEntityReference.asset(.init(spaceID: spaceID, id: review.source.position.asset.id))
        let cash = distributionCash(of: review).map { [LedgerEntityReference.event(.init(spaceID: spaceID, id: $0))] }
        return [position, asset] + (cash ?? [])
    }

    func requireInvestmentActionReversalAlone(_ command: LedgerCommand) throws {
        for case .reviewedInvestmentActionReversal(let review) in command.operations {
            guard command.operations.count == 1, command.detailedHistory, command.reason == review.reason else {
                throw DomainValidationError.invalidValue("investment action reversal requires separate review")
            }
        }
    }
}
