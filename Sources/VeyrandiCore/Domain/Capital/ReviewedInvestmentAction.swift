public import Foundation

/// A reviewed split, quantity correction or received distribution of one holding. It grants no broker authority.
public struct ReviewedInvestmentAction: Hashable, Sendable {
    public let basis: CalculationReadBasis
    public let asset: InvestmentAsset
    public let source: InvestmentHoldingPlan
    public let action: CorporateAction
    /// The lots after a quantity correction.
    public let adjustment: CorporateLotAdjustment?
    /// The record of the lot that a correction up adds.
    public let addedLot: CostLot?
    /// The stated cost of the units that a correction up adds. A missing cost makes the basis unknown.
    public let addedCost: Money?
    /// The basis after a correction down.
    public let treatment: CorporateBasisTreatment?
    /// The cash of a received distribution.
    public let event: LedgerEvent?
    public let reason: String?
    public let cutoff: FinancialDate
    public let timeZoneIdentifier: String

    public init(
        basis: CalculationReadBasis, asset: InvestmentAsset, source: InvestmentHoldingPlan, action: CorporateAction,
        adjustment: CorporateLotAdjustment? = nil, addedLot: CostLot? = nil, addedCost: Money? = nil,
        treatment: CorporateBasisTreatment? = nil, event: LedgerEvent? = nil, reason: String?,
        cutoff: FinancialDate, timeZoneIdentifier: String
    ) throws {
        try source.position.metadata.require(spaceID: basis.spaceID)
        try action.metadata.require(spaceID: basis.spaceID)
        if let event { try event.metadata.require(spaceID: basis.spaceID) }
        guard let zone = DomainTimeZone.zone(for: timeZoneIdentifier), source.position.asset.id == asset.asset.id,
            action.asset.id == asset.asset.id, action.date > source.position.basis.asOf, action.date <= cutoff
        else { throw DomainValidationError.invalidValue("investment action review") }
        let position = ScopedReference<AssetPosition>(spaceID: basis.spaceID, id: source.position.id)
        switch action.kind {
        case .split:
            guard adjustment == nil, addedLot == nil, addedCost == nil, treatment == nil, event == nil else {
                throw DomainValidationError.invalidValue("investment split review")
            }
        case .quantityAdjustment(let named, let increase, _):
            guard named == position, adjustment != nil, event == nil, increase == (addedLot != nil),
                adjustment?.addedLot == addedLot?.id,
                increase ? treatment == nil : (addedCost == nil && treatment != nil)
            else { throw DomainValidationError.invalidValue("investment correction review") }
        case .positionDistribution(let named, _, let cash):
            guard named == position, event?.id == cash.id, adjustment == nil, addedLot == nil, addedCost == nil,
                treatment == nil
            else { throw DomainValidationError.invalidValue("investment distribution review") }
        case .distribution, .conversion: throw DomainValidationError.invalidValue("investment action review")
        }
        self.basis = basis; self.asset = asset; self.source = source; self.action = action
        self.adjustment = adjustment; self.addedLot = addedLot; self.addedCost = addedCost
        self.treatment = treatment; self.event = event; self.reason = reason
        self.cutoff = cutoff; self.timeZoneIdentifier = zone.identifier
    }

    public func requireCurrentDay(at instant: Date) throws {
        guard let today = try DomainTimeZone.day(of: instant, in: timeZoneIdentifier) else {
            throw DomainValidationError.invalidValue("investment financial timezone")
        }
        guard today == cutoff else { throw DomainValidationError.invalidState("investment action review date changed") }
    }

    var acceptedAsset: InvestmentAsset {
        get throws { try asset.replacing(actions: asset.actions + [action]) }
    }

    var acceptedHolding: InvestmentHoldingPlan {
        get throws {
            let old = source.records
            var adjustments = old.adjustmentCosts
            var treatments = old.basisTreatments
            if let addedCost { adjustments[action.id] = addedCost }
            if let treatment { treatments[action.id] = treatment }
            let records = InvestmentHoldingRecords(
                movements: old.movements, lots: old.lots + (addedLot.map { [$0] } ?? []), trades: old.trades,
                disposals: old.disposals, acquisitionTrades: old.acquisitionTrades, cashSelections: old.cashSelections,
                corporateLots: old.corporateLots + (adjustment.map { [$0] } ?? []), movementCosts: old.movementCosts,
                basisTreatments: treatments, adjustmentCosts: adjustments)
            return try .init(position: source.position, costCurrency: source.costCurrency, records: records)
        }
    }
}

extension DomainValidationError {
    /// A split ratio must be a finite decimal. An endless one is a quantity correction.
    public static let investmentActionEndlessRatio = invalidValue("investment split ratio")
    public static let investmentActionNoChange = invalidValue("investment correction without change")
    public static let investmentActionNothingHeld = invalidState("investment action without held quantity")
    /// A quantity correction states a quantity at its date, so no later trade may depend on the old quantity.
    public static let investmentActionBeforeLaterHistory = invalidState("investment correction before later history")
}

public struct InvestmentActionProjection: Hashable, Sendable {
    public let before: InvestmentEvaluation
    public let after: InvestmentEvaluation
    public let beforeBalances: [LedgerUnitBalance]
    public let balances: [LedgerUnitBalance]

    /// Reads the holding with the action added to a copy of the accepted book, so the preview reads what is kept.
    public static func evaluate(
        _ review: ReviewedInvestmentAction, read: FinancialEngineRead, at instant: Date
    ) throws -> Self {
        let book = read.ledger
        guard read.basis == review.basis, book.capital.holdings.contains(review.source),
            book.capital.assets.contains(review.asset), review.source.position.metadata.state.isActive,
            review.asset.asset.metadata.state.isActive, review.action.metadata.state.isActive,
            !review.asset.actions.contains(where: { $0.id == review.action.id }),
            review.event.map({ event in !book.events.contains { $0.id == event.id } }) ?? true
        else { throw DomainValidationError.conflict }
        let before = try InvestmentEngine.evaluate(review.source, read: read, cutoff: review.cutoff, at: instant)
        let holding = try review.acceptedHolding
        let asset = try review.acceptedAsset
        let capital = LedgerCapitalCatalog(
            debts: book.capital.debts,
            assets: book.capital.assets.map { $0.asset.id == asset.asset.id ? asset : $0 },
            holdings: book.capital.holdings.map { $0.position.id == holding.position.id ? holding : $0 },
            noncash: book.capital.noncash,
            snapshots: book.capital.snapshots)
        let candidate = try LedgerBook(
            spaceID: book.spaceID, generation: book.generation, accounts: book.accounts, units: book.units,
            openings: book.openings, events: book.events + (review.event.map { [$0] } ?? []), catalog: book.catalog,
            planning: book.planning, capital: capital, execution: book.execution)
        let afterRead = try FinancialEngineRead(ledger: candidate, basis: read.basis)
        let after = try InvestmentEngine.evaluate(holding, read: afterRead, cutoff: review.cutoff, at: instant)
        return .init(
            before: before, after: after, beforeBalances: try book.balances(asOf: review.cutoff),
            balances: try candidate.balances(asOf: review.cutoff))
    }
}

extension CostBasisEngine {
    /// The lots after a correction down: the oldest lots lose the quantity, each keeping its exact cost per unit.
    public static func reducedOldestFirst(
        _ inventory: CostBasisInventory, by quantity: ExactDecimal
    ) throws -> [CostInventoryLot] {
        var left = quantity
        var kept: [CostInventoryLot] = []
        let ordered = inventory.lots.sorted {
            $0.acquired == $1.acquired
                ? $0.lot.id.rawValue.uuidString < $1.lot.id.rawValue.uuidString : $0.acquired < $1.acquired
        }
        for lot in ordered {
            let taken = min(left, lot.quantity)
            left = try left.subtracting(taken)
            let remaining = try lot.quantity.subtracting(taken)
            guard remaining.isPositive else { continue }
            let share = try ExactRational(remaining).divided(by: ExactRational(lot.quantity))
            kept.append(
                try .init(
                    lot: lot.lot, acquired: lot.acquired, quantity: remaining,
                    cost: lot.cost.map { try $0.scaled(by: share) }))
        }
        guard left.isZero else { throw DomainValidationError.outOfRange("corporate quantity") }
        return kept
    }
}
