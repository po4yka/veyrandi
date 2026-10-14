import Foundation
import VeyrandiCore

struct LedgerWireReviewedInvestmentOpening: Codable {
    let basis: LedgerWireCalculationBasis
    let source: LedgerWireInvestmentHolding
    let opening: LedgerWirePositionBasis
    let currency: String
    let account: LedgerWireReference?
    let lotID: UUID
    let cutoff: LedgerWireDay
    let timeZone: String
    init(_ value: ReviewedInvestmentOpening) {
        basis = .init(value.basis); source = .init(value.source); opening = .init(value.opening)
        currency = value.costCurrency.code; account = value.account.map(LedgerWireReference.init)
        lotID = value.openingLotID.rawValue; cutoff = .init(value.cutoff); timeZone = value.timeZoneIdentifier
    }
    func value() throws -> ReviewedInvestmentOpening {
        try .init(
            basis: basis.value(), source: source.value(), opening: opening.value(), costCurrency: .init(code: currency),
            account: account?.value(), openingLotID: .init(lotID), cutoff: cutoff.value(), timeZoneIdentifier: timeZone)
    }
}

struct LedgerWirePositionBasis: Codable {
    let quantity: String
    let ownership: String
    let cost: LedgerWireMoney?
    let anchor: LedgerWireDay
    let policy: String
    init(_ value: PositionBasis) {
        quantity = value.quantity.canonicalString; ownership = value.ownership.canonicalString
        cost = value.cost.map(LedgerWireMoney.init); anchor = .init(value.asOf); policy = value.costPolicy.rawValue
    }
    func value() throws -> PositionBasis {
        guard let policy = CostBasisPolicy(rawValue: policy) else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            quantity: .init(quantity), ownership: .init(ownership), cost: cost?.value(),
            asOf: anchor.value(), costPolicy: policy)
    }
}
