import CryptoKit
public import Foundation
public import VeyrandiCore

public struct NativeInvestmentPriceInput: Hashable, Sendable {
    public let source: InvestmentAsset
    public let operationID: UUID
    public let quoteID: EntityID<PriceObservation>
    public let cutoff: FinancialDate
    public var date: FinancialDate
    public var currency: Currency?
    public init(source: InvestmentAsset, cutoff: FinancialDate, editing: PriceObservation? = nil) throws {
        if let editing, !source.quotes.contains(editing) { throw DomainValidationError.conflict }
        self.source = source; self.cutoff = cutoff; date = editing?.basis.financialDate ?? cutoff
        operationID = UUID(); quoteID = editing?.id ?? .init(); currency = editing?.basis.unitPrice.currency
    }
}
public struct NativeInvestmentPricePrepared: Hashable, Sendable {
    public let original: InvestmentAsset
    public var originalQuote: PriceObservation? { original.quotes.first { $0.id == quote.id } }
    public var originalSelectedQuote: PriceObservation? {
        original.quotes.first { $0.id == original.selectedQuote?.id }
    }
    public let owner: InvestmentAsset
    public let quote: PriceObservation
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
}
public enum NativeInvestmentPricePreparation {
    public static func prepare(
        _ input: NativeInvestmentPriceInput, price: Money, read: FinancialEngineRead, deviceID: UUID, at instant: Date
    ) throws -> NativeInvestmentPricePrepared {
        guard read.ledger.capital.assets.contains(input.source), input.source.asset.metadata.state.isActive else {
            throw DomainValidationError.conflict
        }
        guard let currency = input.currency else {
            throw DomainValidationError.invalidState("investment price currency required")
        }
        try price.require(currency: currency)
        guard input.date <= input.cutoff else { throw DomainValidationError.outOfRange("future investment price") }
        let prior = input.source.quotes.first { $0.id == input.quoteID }
        let quote = try PriceObservation(
            id: input.quoteID,
            metadata: prior?.metadata ?? .init(spaceID: read.basis.spaceID, createdAt: instant),
            asset: .init(spaceID: read.basis.spaceID, id: input.source.asset.id),
            basis: .init(unitPrice: price, financialDate: input.date, observedAt: instant, origin: .manual))
        var quotes = input.source.quotes
        if let index = quotes.firstIndex(where: { $0.id == quote.id }) {
            quotes[index] = quote
        } else {
            quotes.append(quote)
        }
        let owner = try InvestmentAsset(
            asset: input.source.asset, quotes: quotes, selectedQuote: .init(spaceID: read.basis.spaceID, id: quote.id),
            maximumAgeBySource: input.source.maximumAgeBySource, actions: input.source.actions,
            allocationTarget: input.source.allocationTarget,
            manualFreshnessDays: input.source.manualFreshnessDays)
        let expected = ExpectedLedgerRevision(
            target: .asset(.init(spaceID: read.basis.spaceID, id: input.source.asset.id)),
            revision: input.source.asset.metadata.revision)
        let command = try LedgerCommand(
            identity: .init(
                operationID: input.operationID,
                payloadDigest: digest(input, price: price, read: read, deviceID: deviceID, at: instant),
                expectedRevisions: [expected]),
            operations: [.investmentAsset(owner)], authorDeviceID: deviceID, detailedHistory: true)
        _ = try read.ledger.applying(command, at: instant)
        return .init(original: input.source, owner: owner, quote: quote, command: command, expectedBasis: read.basis)
    }
}

extension NativeInvestmentPricePreparation {
    private static func digest(
        _ input: NativeInvestmentPriceInput, price: Money, read: FinancialEngineRead, deviceID: UUID, at instant: Date
    ) throws -> String {
        let values = [
            input.operationID.uuidString, input.quoteID.rawValue.uuidString, input.source.asset.id.rawValue.uuidString,
            String(input.source.asset.metadata.revision.rawValue), price.amount.canonicalString, price.currency.code,
            String(describing: input.date), String(describing: input.cutoff), deviceID.uuidString,
            String(instant.timeIntervalSinceReferenceDate), read.basis.storeID.uuidString,
            read.basis.principal.rawValue.uuidString, String(read.basis.storeGeneration.rawValue),
            String(read.basis.accessRevision.generation.rawValue),
        ]
        return SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
    }
}
