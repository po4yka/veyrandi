import CryptoKit
public import Foundation
public import VeyrandiCore

public enum NativeInvestmentActionKind: Hashable, Sendable {
    case split(numerator: ExactDecimal, denominator: ExactDecimal)
    /// The quantity held after the correction. A cost states what the added units cost.
    case correction(quantity: ExactDecimal, addedCost: Money?)
    case distribution(amount: Money, unit: ScopedReference<AccountUnit>)
}

public struct NativeInvestmentActionInput: Hashable, Sendable {
    public let source: InvestmentHoldingPlan
    public let operationID: UUID
    public let actionID: EntityID<CorporateAction>
    public let lotID: EntityID<CostLot>
    public let eventID: EntityID<LedgerEvent>
    public let componentID: EntityID<EventComponent>
    public let movementID: EntityID<AccountMovement>
    public let cutoff: FinancialDate
    public let timeZoneIdentifier: String
    public var date: FinancialDate
    public var reason = ""
    public init(source: InvestmentHoldingPlan, cutoff: FinancialDate, timeZoneIdentifier: String) {
        self.source = source; self.cutoff = cutoff; self.timeZoneIdentifier = timeZoneIdentifier; date = cutoff
        operationID = UUID(); actionID = .init(); lotID = .init(); eventID = .init(); componentID = .init()
        movementID = .init()
    }
}

public struct NativeInvestmentActionPrepared: Hashable, Sendable {
    public let review: ReviewedInvestmentAction
    public let projection: InvestmentActionProjection
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
    public let preparedAt: Date
    public var quantityBefore: ExactDecimal? { projection.before.holding.value?.quantity }
    public var quantityAfter: ExactDecimal? { projection.after.holding.value?.quantity }
    public var basisBefore: ExactQuantity? { projection.before.holding.value?.currentBasis }
    public var basisAfter: ExactQuantity? { projection.after.holding.value?.currentBasis }
}

/// Prepares one reviewed corporate action. A successful dry run is not execution authority.
public enum NativeInvestmentActionPreparation {
    public static func prepare(
        _ input: NativeInvestmentActionInput, kind: NativeInvestmentActionKind, read: FinancialEngineRead,
        deviceID: UUID, at instant: Date
    ) throws -> NativeInvestmentActionPrepared {
        let space = read.basis.spaceID
        guard let asset = read.ledger.capital.assets.first(where: { $0.asset.id == input.source.position.asset.id })
        else { throw DomainValidationError.missingReference("investment asset") }
        let parts = try parts(input, kind: kind, asset: asset, read: read, at: instant)
        let reason = input.reason.trimmingCharacters(in: .whitespacesAndNewlines)
        guard reason.count <= 200, parts.needsReason ? !reason.isEmpty : true else {
            throw DomainValidationError.invalidValue("investment action reason")
        }
        let review = try ReviewedInvestmentAction(
            basis: read.basis, asset: asset, source: input.source, action: parts.action, adjustment: parts.adjustment,
            addedLot: parts.addedLot, addedCost: parts.addedCost, treatment: parts.treatment, event: parts.event,
            reason: reason.isEmpty ? nil : reason, cutoff: input.cutoff, timeZoneIdentifier: input.timeZoneIdentifier)
        try review.requireCurrentDay(at: instant)
        let projection = try InvestmentActionProjection.evaluate(review, read: read, at: instant)
        let command = try LedgerCommand(
            identity: .init(
                operationID: input.operationID, payloadDigest: digest(review, input: input, deviceID, at: instant),
                expectedRevisions: expectedRevisions(review)),
            operations: [.reviewedInvestmentAction(review)], authorDeviceID: deviceID, detailedHistory: true,
            reason: review.reason)
        _ = try read.ledger.applying(command, at: instant)
        return .init(
            review: review, projection: projection, command: command, expectedBasis: read.basis, preparedAt: instant)
    }

    /// Reconstructs display facts from the exact retained intent while its source is still current.
    public static func retained(
        _ retained: NativeReviewedLedgerCommand, read: FinancialEngineRead
    ) throws -> NativeInvestmentActionPrepared {
        guard retained.basis == read.basis, retained.command.operations.count == 1,
            case .reviewedInvestmentAction(let review) = retained.command.operations[0],
            retained.command.identity.expectedRevisions == expectedRevisions(review)
        else { throw DomainValidationError.conflict }
        let projection = try InvestmentActionProjection.evaluate(review, read: read, at: retained.preparedAt)
        return .init(
            review: review, projection: projection, command: retained.command, expectedBasis: read.basis,
            preparedAt: retained.preparedAt)
    }
}

extension NativeInvestmentActionPreparation {
    private struct Parts {
        var action: CorporateAction
        var adjustment: CorporateLotAdjustment?
        var addedLot: CostLot?
        var addedCost: Money?
        var treatment: CorporateBasisTreatment?
        var event: LedgerEvent?
        var needsReason = true
    }

    private static func parts(
        _ input: NativeInvestmentActionInput, kind: NativeInvestmentActionKind, asset: InvestmentAsset,
        read: FinancialEngineRead, at instant: Date
    ) throws -> Parts {
        let space = read.basis.spaceID
        let metadata = try RecordMetadata(spaceID: space, createdAt: instant)
        let assetReference = ScopedReference<Asset>(spaceID: space, id: asset.asset.id)
        func action(_ kind: CorporateActionKind) throws -> CorporateAction {
            try .init(id: input.actionID, metadata: metadata, asset: assetReference, date: input.date, kind: kind)
        }
        switch kind {
        case .split(let numerator, let denominator):
            return .init(action: try action(.split(ratio: ratio(numerator, denominator))))
        case .correction(let quantity, let cost):
            return try correction(input, quantity: quantity, cost: cost, metadata: metadata, read: read, at: instant) {
                try action($0)
            }
        case .distribution(let amount, let unit):
            let held = try quantity(input.source, at: input.date, read: read, at: instant)
            guard held.isPositive else { throw DomainValidationError.investmentActionNothingHeld }
            let event = try distributionCash(input, amount: amount, unit: unit, metadata: metadata, read: read, instant)
            return .init(
                action: try action(
                    .positionDistribution(
                        position: .init(spaceID: space, id: input.source.position.id), amount: amount,
                        cashEvent: .init(spaceID: space, id: event.id))),
                event: event, needsReason: false)
        }
    }

    /// The ratio as a finite decimal. An endless ratio has no exact quantity, so it needs a quantity correction.
    private static func ratio(_ numerator: ExactDecimal, _ denominator: ExactDecimal) throws -> ExactDecimal {
        guard numerator.isPositive, denominator.isPositive else {
            throw DomainValidationError.outOfRange("corporate action quantity")
        }
        let exact = try ExactRational(numerator).divided(by: ExactRational(denominator))
        let candidate = try ExactDecimal("\(numerator.decimalValue / denominator.decimalValue)")
        guard ExactRational(candidate) == exact else { throw DomainValidationError.investmentActionEndlessRatio }
        return candidate
    }

    private static func quantity(
        _ source: InvestmentHoldingPlan, at day: FinancialDate, read: FinancialEngineRead, at instant: Date
    ) throws -> ExactDecimal {
        guard let value = try InvestmentEngine.evaluate(source, read: read, cutoff: day, at: instant).holding.value
        else { throw DomainValidationError.investmentActionNothingHeld }
        return value.quantity
    }

    // The correction states a quantity at its date, so its lots replace the inventory at the start of that date.
    // swiftlint:disable:next function_parameter_count
    private static func correction(
        _ input: NativeInvestmentActionInput, quantity target: ExactDecimal, cost: Money?, metadata: RecordMetadata,
        read: FinancialEngineRead, at instant: Date, action: (CorporateActionKind) throws -> CorporateAction
    ) throws -> Parts {
        let source = input.source
        let space = read.basis.spaceID
        let hasLaterTrade = source.records.trades.contains {
            $0.metadata.state.hasFinancialEffect && $0.terms.date > input.date
        }
        guard !hasLaterTrade else { throw DomainValidationError.investmentActionBeforeLaterHistory }
        let held = try quantity(source, at: input.date, read: read, at: instant)
        guard target != held else { throw DomainValidationError.investmentActionNoChange }
        let start = try input.date.adding(days: -1)
        let evaluation = try InvestmentEngine.evaluate(source, read: read, cutoff: start, at: instant)
        guard let inventory = evaluation.cost.value?.inventory else {
            throw DomainValidationError.invalidState("investment inventory unavailable")
        }
        let position = ScopedReference<AssetPosition>(spaceID: space, id: source.position.id)
        let reference = ScopedReference<CorporateAction>(spaceID: space, id: input.actionID)
        func total(_ lots: [CostInventoryLot]) throws -> ExactQuantity? {
            try lots.reduce(ExactQuantity?.some(.init(value: .zero, unit: .money(source.costCurrency)))) { sum, lot in
                guard let sum, let cost = lot.cost else { return nil }
                return try sum.adding(cost)
            }
        }
        if target > held {
            guard target != held else { throw DomainValidationError.investmentActionNoChange }
            let added = try target.subtracting(held)
            if let cost { try cost.require(currency: source.costCurrency) }
            let lot = try CostLot(
                id: input.lotID, metadata: metadata, position: position,
                basis: .init(acquired: input.date, quantity: added, cost: cost))
            let addedLot = try CostInventoryLot(
                lot: .init(spaceID: space, id: lot.id), acquired: input.date, quantity: added,
                cost: cost.map(MoneyCalculations.quantity))
            let lots = inventory.lots + [addedLot]
            let basis = try total(lots)
            return .init(
                action: try action(.quantityAdjustment(position: position, increase: true, quantity: added)),
                adjustment: .init(
                    action: reference, lots: lots, basis: basis.map { .replacement($0) } ?? .unknown, addedLot: lot.id),
                addedLot: lot, addedCost: cost)
        }
        let removed = try held.subtracting(target)
        let lots = try CostBasisEngine.reducedOldestFirst(inventory, by: removed)
        let treatment: CorporateBasisTreatment = try total(lots).map { .replacement($0) } ?? .unknown
        return .init(
            action: try action(.quantityAdjustment(position: position, increase: false, quantity: removed)),
            adjustment: .init(action: reference, lots: lots, basis: treatment), treatment: treatment)
    }

    // swiftlint:disable:next function_parameter_count
    private static func distributionCash(
        _ input: NativeInvestmentActionInput, amount: Money, unit reference: ScopedReference<AccountUnit>,
        metadata: RecordMetadata, read: FinancialEngineRead, _ instant: Date
    ) throws -> LedgerEvent {
        try reference.require(spaceID: read.basis.spaceID)
        guard let unit = read.ledger.units.first(where: { $0.id == reference.id }), unit.metadata.state.isActive,
            read.ledger.accounts.contains(where: { $0.id == unit.account.id && $0.metadata.state.isActive })
        else { throw DomainValidationError.invalidState("investment cash unit unavailable") }
        guard amount.currency == input.source.costCurrency, unit.currency == amount.currency else {
            throw DomainValidationError.currencyMismatch
        }
        let component = try EventComponent(
            id: input.componentID, metadata: metadata, purpose: .income, amount: amount)
        let movement = try AccountMovement(
            id: input.movementID, metadata: metadata,
            component: .init(spaceID: metadata.spaceID, id: component.id), unit: unit, amount: amount)
        return try .init(
            id: input.eventID, metadata: metadata, dates: .init(financialDate: input.date, recordedAt: instant),
            content: .init(components: [component], movements: [movement]))
    }

    private static func expectedRevisions(_ review: ReviewedInvestmentAction) -> [ExpectedLedgerRevision] {
        let space = review.basis.spaceID
        return [
            .init(
                target: .assetPosition(.init(spaceID: space, id: review.source.position.id)),
                revision: review.source.position.metadata.revision),
            .init(
                target: .asset(.init(spaceID: space, id: review.asset.asset.id)),
                revision: review.asset.asset.metadata.revision),
        ]
    }

    private static func digest(
        _ review: ReviewedInvestmentAction, input: NativeInvestmentActionInput, _ deviceID: UUID, at instant: Date
    ) throws -> String {
        let basis = review.basis
        let values = [
            input.operationID.uuidString, review.action.id.rawValue.uuidString, String(describing: review.action.kind),
            String(describing: review.action.date), review.source.position.id.rawValue.uuidString,
            String(review.source.position.metadata.revision.rawValue),
            String(review.asset.asset.metadata.revision.rawValue), review.addedCost?.amount.canonicalString ?? "",
            review.reason ?? "", String(describing: review.cutoff), review.timeZoneIdentifier,
            basis.spaceID.rawValue.uuidString, basis.storeID.uuidString, basis.principal.rawValue.uuidString,
            String(basis.storeGeneration.rawValue), String(basis.accessRevision.generation.rawValue),
            deviceID.uuidString, String(instant.timeIntervalSinceReferenceDate),
        ]
        return SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
    }
}
