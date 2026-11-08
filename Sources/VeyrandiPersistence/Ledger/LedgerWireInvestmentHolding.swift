import Foundation
import VeyrandiCore

struct LedgerWireInvestmentHolding: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let asset: LedgerWireReference
    let account: LedgerWireReference?
    let quantity: String
    let ownership: String
    let cost: LedgerWireMoney?
    let anchor: LedgerWireDay
    let policy: String
    let currency: String
    let included: Bool
    let image: LedgerWireReference?
    let records: LedgerWireInvestmentRecords
    init(_ value: InvestmentHoldingPlan) {
        id = value.position.id.rawValue; metadata = .init(value.position.metadata)
        asset = .init(value.position.asset); account = value.position.account.map(LedgerWireReference.init)
        quantity = value.position.basis.quantity.canonicalString
        ownership = value.position.basis.ownership.canonicalString
        cost = value.position.basis.cost.map(LedgerWireMoney.init); anchor = .init(value.position.basis.asOf)
        policy = value.position.basis.costPolicy.rawValue; currency = value.costCurrency.code
        included = value.position.includedInNetWorth; image = value.position.image.map(LedgerWireReference.init)
        records = .init(value.records)
    }
    func value() throws -> InvestmentHoldingPlan {
        guard let policy = CostBasisPolicy(rawValue: policy) else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            position: .init(
                id: .init(id), metadata: metadata.value(), asset: asset.value(),
                account: account?.value(),
                basis: .init(
                    quantity: .init(quantity), ownership: .init(ownership),
                    cost: cost?.value(), asOf: anchor.value(), costPolicy: policy),
                includedInNetWorth: included, image: image?.value()),
            costCurrency: .init(code: currency), records: records.value())
    }
}

struct LedgerWireInvestmentQuantity: Codable {
    let numerator: String
    let denominator: String
    let currency: String?
    init(_ value: ExactQuantity) {
        numerator = value.value.canonicalNumerator; denominator = value.value.canonicalDenominator
        if case .money(let money) = value.unit { currency = money.code } else { currency = nil }
    }
    func value() throws -> ExactQuantity {
        guard let currency else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            value: .init(canonicalNumerator: numerator, canonicalDenominator: denominator),
            unit: .money(.init(code: currency)))
    }
}
