import CryptoKit
public import Foundation
public import VeyrandiCore

/// Current and target weights of the held assets. An adjustment estimate exists only when every price is known, the
/// total is positive, and the targets total 100 percent.
public struct NativePortfolioReview: Hashable, Sendable {
    public enum State: Hashable, Sendable { case ready, missingPrices, zeroTotal, incompleteTargets }
    public struct Line: Hashable, Sendable {
        public let asset: EntityID<Asset>
        public let name: String
        public let value: Money?
        public let currentWeight: ExactRational?
        public let target: ExactDecimal?
        public let adjustment: Money?
    }
    public let state: State
    public let total: Money?
    public let targetTotal: ExactDecimal
    public let lines: [Line]
    public let isEstimated: Bool

    private struct Valued {
        var valuations: [AssetValuation] = []
        var unpriced: [ScopedReference<Asset>] = []
        var estimated = false
        var held: [EntityID<Asset>] = []
    }

    fileprivate static func resolvedHoldings(
        _ read: FinancialEngineRead, context: FinancialCalculationContext
    ) throws -> [(asset: InvestmentAsset, holding: AssetHolding?)] {
        let assets = read.ledger.capital.assets
        return try read.ledger.capital.holdings.compactMap { plan in
            guard plan.position.metadata.state.hasFinancialEffect, plan.position.basis.asOf <= context.cutoff,
                let asset = assets.first(where: { $0.asset.id == plan.position.asset.id })
            else { return nil }
            let holding = try AssetPositionRun.evaluate(
                plan.holdingInput(asset: asset, assets: assets, events: read.ledger.events, units: read.ledger.units),
                context: context, currentBasis: read.basis
            ).value
            return (holding?.pricedAsset(source: asset, assets: assets) ?? asset, holding)
        }
    }

    private static func valued(
        _ read: FinancialEngineRead, query: NativeOverviewQuery, context: FinancialCalculationContext
    ) throws -> Valued {
        var valued = Valued()
        for (priced, found) in try resolvedHoldings(read, context: context) {
            if !valued.held.contains(priced.asset.id) { valued.held.append(priced.asset.id) }
            let reference = ScopedReference<Asset>(spaceID: read.basis.spaceID, id: priced.asset.id)
            guard let holding = found else { valued.unpriced.append(reference); continue }
            let policy = try ValuationQuotePolicy(
                asOfInstant: query.valuationInstant, maximumAgeBySource: priced.maximumAgeBySource,
                explicitQuote: priced.selectedQuote)
            let valuation = try ValuationEngine.evaluate(
                holding: holding, quotes: priced.selectedQuote == nil ? [] : priced.quotes, policy: policy,
                context: context, currentBasis: read.basis)
            guard let result = valuation.value, result.reportingValue != nil else {
                valued.unpriced.append(reference); continue
            }
            valued.valuations.append(result)
            if case .money(let currency) = result.originalValue.unit, currency != query.reportingCurrency {
                valued.estimated = true
            }
        }
        return valued
    }

    private static func allocationTargets(
        _ targets: [(EntityID<Asset>, ExactDecimal)], in spaceID: SpaceID
    ) throws -> [PortfolioAllocationTarget] {
        try targets.map { try PortfolioAllocationTarget(asset: .init(spaceID: spaceID, id: $0.0), weight: $0.1) }
    }

    public static func read(_ read: FinancialEngineRead, query: NativeOverviewQuery) throws -> NativePortfolioReview {
        let context = try FinancialCalculationContext(
            basis: read.basis, cutoff: query.today, reportingCurrency: query.reportingCurrency, rates: query.rates)
        let assets = read.ledger.capital.assets
        let valued = try valued(read, query: query, context: context)
        let valuations = valued.valuations, unpriced = valued.unpriced
        let held = valued.held.compactMap { id in assets.first { $0.asset.id == id } }
        let targets = held.compactMap { asset in
            asset.allocationTarget.map { (asset.asset.id, $0) }
        }
        let targetTotal = try targets.reduce(ExactDecimal.zero) { try $0.adding($1.1) }
        var values: [EntityID<Asset>: ExactQuantity] = [:]
        var total = ExactQuantity(value: .zero, unit: .money(query.reportingCurrency))
        for valuation in valuations {
            guard let value = valuation.reportingValue else { continue }
            values[valuation.holding.asset.id] = try values[valuation.holding.asset.id]?.adding(value) ?? value
            total = try total.adding(value)
        }
        let complete = unpriced.isEmpty
        let state: State =
            !complete
            ? .missingPrices
            : !total.value.isPositive
                ? .zeroTotal
                : targetTotal != .one ? .incompleteTargets : .ready
        var adjustments: [EntityID<Asset>: Money] = [:]
        if state == .ready {
            let allocation = try PortfolioAllocationEngine.evaluate(
                valuations: valuations, targets: allocationTargets(targets, in: read.basis.spaceID), unpriced: [],
                context: context, currentBasis: read.basis)
            for line in allocation.value?.lines ?? [] {
                adjustments[line.asset.id] = try money(line.rebalanceValue)
            }
        }
        let lines = try held.map { asset in
            let value = values[asset.asset.id]
            let priced = !unpriced.contains { $0.id == asset.asset.id }
            let weight =
                try complete && total.value.isPositive && priced
                ? (value?.value ?? .zero).divided(by: total.value) : nil
            return Line(
                asset: asset.asset.id, name: asset.asset.definition.name,
                value: priced ? try value.map(money) : nil, currentWeight: weight, target: asset.allocationTarget,
                adjustment: adjustments[asset.asset.id])
        }
        return .init(
            state: state, total: complete ? try money(total) : nil, targetTotal: targetTotal, lines: lines,
            isEstimated: valued.estimated)
    }

    private static func money(_ value: ExactQuantity) throws -> Money {
        guard case .money(let currency) = value.unit else { throw DomainValidationError.currencyMismatch }
        return try MoneyCalculations.quantize(value, using: .init(scale: currency.minorUnits)).money
    }
}

public struct NativePortfolioTargetsPrepared: Hashable, Sendable {
    public let owners: [InvestmentAsset]
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
    public let preparedAt: Date
}

/// Saves all changed allocation targets as one command, so a retry cannot apply a part of them.
public enum NativePortfolioTargetsPreparation {
    public struct Request: Sendable {
        public let targets: [EntityID<Asset>: ExactDecimal?]
        public let operationID: UUID
        public let query: NativeOverviewQuery

        public init(targets: [EntityID<Asset>: ExactDecimal?], operationID: UUID, query: NativeOverviewQuery) {
            self.targets = targets
            self.operationID = operationID
            self.query = query
        }
    }

    public static func prepare(
        _ request: Request, read: FinancialEngineRead, deviceID: UUID, at instant: Date
    ) throws -> NativePortfolioTargetsPrepared {
        let targets = request.targets, query = request.query
        let context = try FinancialCalculationContext(
            basis: read.basis, cutoff: query.today, reportingCurrency: query.reportingCurrency, rates: query.rates)
        let held = Set(try NativePortfolioReview.resolvedHoldings(read, context: context).map { $0.asset.asset.id })
        guard Set(targets.keys).isSubset(of: held) else { throw DomainValidationError.conflict }
        var owners: [InvestmentAsset] = []
        var expected: [ExpectedLedgerRevision] = []
        for (id, target) in targets.sorted(by: { $0.key.rawValue.uuidString < $1.key.rawValue.uuidString }) {
            guard let source = read.ledger.capital.assets.first(where: { $0.asset.id == id }),
                source.asset.metadata.state.isActive
            else { throw DomainValidationError.conflict }
            guard source.allocationTarget != target else { continue }
            owners.append(try source.replacing(allocationTarget: target))
            expected.append(
                .init(
                    target: .asset(.init(spaceID: read.basis.spaceID, id: id)),
                    revision: source.asset.metadata.revision))
        }
        guard !owners.isEmpty else { throw DomainValidationError.invalidValue("portfolio targets without change") }
        var sum = ExactDecimal.zero
        for asset in read.ledger.capital.assets where held.contains(asset.asset.id) {
            let stated = targets.index(forKey: asset.asset.id).map { targets[$0].value }
            if let target = stated ?? asset.allocationTarget { sum = try sum.adding(target) }
        }
        guard sum <= .one else { throw DomainValidationError.portfolioTargetsExceedTotal }
        let basis = read.basis
        let values =
            [
                request.operationID.uuidString, basis.storeID.uuidString, basis.spaceID.rawValue.uuidString,
                String(basis.storeGeneration.rawValue), deviceID.uuidString,
                String(instant.timeIntervalSinceReferenceDate),
            ]
            + owners.map {
                $0.asset.id.rawValue.uuidString + ":" + String($0.asset.metadata.revision.rawValue) + ":"
                    + ($0.allocationTarget?.canonicalString ?? "")
            }
        let digest = SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
        let command = try LedgerCommand(
            identity: .init(operationID: request.operationID, payloadDigest: digest, expectedRevisions: expected),
            operations: owners.map { .investmentAsset($0) }, authorDeviceID: deviceID, detailedHistory: true)
        _ = try read.ledger.applying(command, at: instant)
        return .init(owners: owners, command: command, expectedBasis: basis, preparedAt: instant)
    }
}

extension DomainValidationError {
    public static let portfolioTargetsExceedTotal = invalidValue("portfolio targets exceed 100 percent")
}
