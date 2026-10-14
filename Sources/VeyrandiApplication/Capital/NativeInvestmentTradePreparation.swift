import CryptoKit
public import Foundation
public import VeyrandiCore

public struct NativeInvestmentTradeInput: Hashable, Sendable {
    public let source: InvestmentHoldingPlan
    public let operationID: UUID
    public let eventID: EntityID<LedgerEvent>
    public let movementID: EntityID<AssetMovement>
    public let tradeID: EntityID<Trade>
    public let acquisitionLotID: EntityID<CostLot>
    public let disposalIDs: [EntityID<CostLot>: EntityID<LotDisposal>]
    public let components: [EntityID<EventComponent>]
    public let cashMovements: [EntityID<AccountMovement>]
    public let cutoff: FinancialDate
    public let timeZoneIdentifier: String
    public let side: TradeSide
    public var unit: ScopedReference<AccountUnit>?
    public var date: FinancialDate
    public var selectedLots: [SpecificLotQuantity] = []
    public init(source: InvestmentHoldingPlan, side: TradeSide, cutoff: FinancialDate, timeZoneIdentifier: String) {
        self.source = source; self.side = side; self.cutoff = cutoff; self.timeZoneIdentifier = timeZoneIdentifier
        operationID = UUID(); eventID = .init(); movementID = .init(); tradeID = .init(); acquisitionLotID = .init()
        disposalIDs = Dictionary(uniqueKeysWithValues: source.records.lots.map { ($0.id, .init()) })
        components = [.init(), .init()]; cashMovements = [.init(), .init()]; date = cutoff
    }
}
public struct NativeInvestmentTradeAmounts: Hashable, Sendable {
    public let quantity: ExactDecimal
    public let gross: Money
    public let fees: Money
    public init(quantity: ExactDecimal, gross: Money, fees: Money) {
        self.quantity = quantity; self.gross = gross; self.fees = fees
    }
}
public struct NativeInvestmentTradePrepared: Hashable, Sendable {
    public let review: ReviewedInvestmentTrade
    public let asset: InvestmentAsset
    public let cashUnit: AccountUnit
    public let account: Account
    public let projection: InvestmentTradeProjection
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
}
public enum NativeInvestmentTradePreparation {
    public static func prepare(
        _ input: NativeInvestmentTradeInput, amounts: NativeInvestmentTradeAmounts,
        read: FinancialEngineRead, deviceID: UUID, at instant: Date
    ) throws -> NativeInvestmentTradePrepared {
        guard let reference = input.unit else {
            throw DomainValidationError.invalidState("investment cash unit required")
        }
        try reference.require(spaceID: read.basis.spaceID)
        guard let unit = read.ledger.units.first(where: { $0.id == reference.id }), unit.metadata.state.isActive,
            read.ledger.accounts.contains(where: { $0.id == unit.account.id && $0.metadata.state.isActive })
        else { throw DomainValidationError.invalidState("investment cash unit unavailable") }
        let currency = input.source.costCurrency
        guard unit.currency == currency else { throw DomainValidationError.currencyMismatch }
        try amounts.gross.require(currency: currency); try amounts.fees.require(currency: currency)
        let metadata = try RecordMetadata(spaceID: read.basis.spaceID, createdAt: instant)
        let terms = try TradeTerms(
            side: input.side, quantity: amounts.quantity, gross: amounts.gross, fees: amounts.fees, date: input.date)
        let event = try cashEvent(input, terms: terms, unit: unit, metadata: metadata, at: instant)
        let position = ScopedReference<AssetPosition>(spaceID: read.basis.spaceID, id: input.source.position.id)
        let eventReference = ScopedReference<LedgerEvent>(spaceID: read.basis.spaceID, id: event.id)
        let movement = try AssetMovement(
            id: input.movementID, metadata: metadata, position: position,
            definition: .init(
                kind: input.side == .buy ? .acquisition : .disposal, quantity: amounts.quantity, date: input.date,
                cashEvent: eventReference))
        let trade = try Trade(
            id: input.tradeID, metadata: metadata, position: position, cashEvent: eventReference, terms: terms)
        let review = try ReviewedInvestmentTrade(
            basis: read.basis, source: input.source, event: event, movement: movement,
            trade: trade, acquisitionLotID: input.acquisitionLotID, disposalIDs: input.disposalIDs,
            selectedLots: input.selectedLots,
            cutoff: input.cutoff, timeZoneIdentifier: input.timeZoneIdentifier)
        try review.requireCurrentDay(at: instant)
        let projection = try InvestmentTradeProjection.evaluate(review, read: read)
        let expected = ExpectedLedgerRevision(
            target: .assetPosition(position), revision: input.source.position.metadata.revision)
        let command = try LedgerCommand(
            identity: .init(
                operationID: input.operationID,
                payloadDigest: digest(input, terms: terms, basis: read.basis, deviceID: deviceID, at: instant),
                expectedRevisions: [expected]), operations: [.reviewedInvestmentTrade(review)],
            authorDeviceID: deviceID, detailedHistory: true)
        _ = try read.ledger.applying(command, at: instant)
        guard let asset = read.ledger.capital.assets.first(where: { $0.asset.id == input.source.position.asset.id }),
            let account = read.ledger.accounts.first(where: { $0.id == unit.account.id })
        else { throw DomainValidationError.missingReference("investment review owner") }
        return .init(
            review: review, asset: asset, cashUnit: unit, account: account, projection: projection, command: command,
            expectedBasis: read.basis)
    }
}

extension NativeInvestmentTradePreparation {
    private static func cashEvent(
        _ input: NativeInvestmentTradeInput, terms: TradeTerms, unit: AccountUnit, metadata: RecordMetadata,
        at instant: Date
    ) throws -> LedgerEvent {
        let portions: [(Money, ComponentPurpose)] = [(terms.gross, .assetPrincipal), (terms.fees, .fee)]
        var components: [EventComponent] = []; var movements: [AccountMovement] = []
        for (index, portion) in portions.enumerated() where !portion.0.isZero {
            let component = try EventComponent(
                id: input.components[index], metadata: metadata, purpose: portion.1, amount: portion.0)
            let incoming = terms.side == .sell && portion.1 == .assetPrincipal
            let money = try incoming ? portion.0 : portion.0.negated()
            let movement = try AccountMovement(
                id: input.cashMovements[index], metadata: metadata,
                component: .init(spaceID: metadata.spaceID, id: component.id), unit: unit, amount: money)
            components.append(component); movements.append(movement)
        }
        return try .init(
            id: input.eventID, metadata: metadata, dates: .init(financialDate: input.date, recordedAt: instant),
            content: .init(components: components, movements: movements))
    }
    private static func digest(
        _ input: NativeInvestmentTradeInput, terms: TradeTerms, basis: CalculationReadBasis, deviceID: UUID,
        at instant: Date
    ) throws -> String {
        let values = [
            input.operationID.uuidString, input.eventID.rawValue.uuidString, input.tradeID.rawValue.uuidString,
            input.movementID.rawValue.uuidString, input.acquisitionLotID.rawValue.uuidString,
            input.source.position.id.rawValue.uuidString, String(input.source.position.metadata.revision.rawValue),
            input.unit?.id.rawValue.uuidString ?? "", terms.side.rawValue, terms.quantity.canonicalString,
            terms.gross.amount.canonicalString, terms.fees.amount.canonicalString, terms.gross.currency.code,
            String(describing: terms.date), String(describing: input.cutoff), input.timeZoneIdentifier,
            input.source.position.basis.costPolicy.rawValue, basis.spaceID.rawValue.uuidString,
            basis.storeID.uuidString,
            basis.principal.rawValue.uuidString, String(basis.storeGeneration.rawValue),
            String(basis.accessRevision.generation.rawValue),
            deviceID.uuidString, String(instant.timeIntervalSinceReferenceDate),
        ]
        let selected = input.selectedLots.map { $0.lot.id.rawValue.uuidString + ":" + $0.quantity.canonicalString }
            .sorted()
        let ids = input.disposalIDs.map { $0.key.rawValue.uuidString + ":" + $0.value.rawValue.uuidString }.sorted()
        return SHA256.hash(data: try JSONEncoder().encode(values + selected + ids)).map { String(format: "%02x", $0) }
            .joined()
    }
}
