import Foundation
import VeyrandiCore

struct LedgerWireRefundLink: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let refund: LedgerWireReference
    let purchase: LedgerWireReference?
    let amount: LedgerWireMoney
    let covered: LedgerWireMoney?
    let rate: LedgerWireRate?

    init(_ link: RefundLink) {
        id = link.id.rawValue
        metadata = .init(link.metadata)
        refund = .init(link.refund)
        purchase = link.purchase.map(LedgerWireReference.init)
        amount = .init(link.amount)
        covered = link.allocation.coverageBasis.map { .init($0.purchaseMoney) }
        rate = link.allocation.coverageBasis?.conversionBasis.map(LedgerWireRate.init)
    }

    func value() throws -> RefundLink {
        guard covered != nil || rate == nil else { throw LedgerPersistenceError.invalidArchive }
        let coverage = try covered.map {
            try RefundCoverageBasis(purchaseMoney: $0.value(), conversionBasis: rate?.value())
        }
        let money = try amount.value()
        return try .init(
            id: .init(id), metadata: metadata.value(),
            allocation: .init(
                refund: refund.value(), purchase: purchase?.value(), amount: money, coverageBasis: coverage),
            received: money)
    }
}
