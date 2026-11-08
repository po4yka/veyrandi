import Foundation
import VeyrandiCore

struct LedgerWireInvestmentAsset: Codable {
    struct Quote: Codable {

        let id: UUID
        let metadata: LedgerWireMetadata
        let asset: LedgerWireReference
        let price: LedgerWireMoney
        let date: LedgerWireDay
        let observed: Date
        let expires: Date?
        let origin: LedgerWirePriceOrigin
        init(_ value: PriceObservation) {
            id = value.id.rawValue; metadata = .init(value.metadata); asset = .init(value.asset)
            price = .init(value.basis.unitPrice); date = .init(value.basis.financialDate)
            observed = value.basis.observedAt; expires = value.basis.expiresAt
            switch value.basis.origin {
            case .manual: origin = .manual
            case .provider(let name, let vintage): origin = .provider(name, vintage)
            }
        }
        func value() throws -> PriceObservation {
            let source: PriceOrigin
            switch origin {
            case .manual: source = .manual
            case .provider(let name, let vintage): source = .provider(identifier: name, vintage: vintage)
            }
            return try .init(
                id: .init(id), metadata: metadata.value(), asset: asset.value(),
                basis: .init(
                    unitPrice: price.value(), financialDate: date.value(), observedAt: observed,
                    expiresAt: expires, origin: source))
        }
    }
    let id: UUID
    let metadata: LedgerWireMetadata
    let name: String
    let kind: String
    let symbol: String?
    let unit: String
    let precision: Int
    let quotes: [Quote]
    let selected: LedgerWireReference?
    let freshness: [String: Double]
    let manualFreshness: Int
    let actions: [LedgerWireCorporateAction]
    let target: String?
    init(_ value: InvestmentAsset) {
        id = value.asset.id.rawValue; metadata = .init(value.asset.metadata); name = value.asset.definition.name
        kind = value.asset.definition.kind.rawValue; symbol = value.asset.definition.symbol
        unit = value.asset.definition.unitName; precision = value.asset.definition.quantityPrecision
        quotes = value.quotes.map(Quote.init); selected = value.selectedQuote.map(LedgerWireReference.init)
        freshness = value.maximumAgeBySource; manualFreshness = value.manualFreshnessDays
        actions = value.actions.map(LedgerWireCorporateAction.init)
        target = value.allocationTarget?.canonicalString
    }
    func value() throws -> InvestmentAsset {
        guard let kind = AssetKind(rawValue: kind) else { throw LedgerPersistenceError.invalidArchive }
        let asset = try Asset(
            id: .init(id), metadata: metadata.value(),
            definition: .init(name: name, kind: kind, symbol: symbol, unitName: unit, quantityPrecision: precision))
        return try .init(
            asset: asset, quotes: quotes.map { try $0.value() }, selectedQuote: selected?.value(),
            maximumAgeBySource: freshness, actions: actions.map { try $0.value() },
            allocationTarget: target.map { try ExactDecimal($0) }, manualFreshnessDays: manualFreshness)
    }
}

enum LedgerWirePriceOrigin: Codable { case manual, provider(String, String) }
