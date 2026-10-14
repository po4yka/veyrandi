import Foundation
import VeyrandiCore

struct LedgerWireReviewedSubscription: Codable {
    let plan: LedgerWireSubscription
    let original: LedgerWireSubscription?
    let basis: LedgerWireCalculationBasis
    let cutoff: LedgerWireDay
    let timeZone: String
    let preparedAt: Date
    init(_ value: ReviewedSubscriptionOwner) {
        plan = .init(value.plan); original = value.original.map(LedgerWireSubscription.init)
        basis = .init(value.basis); cutoff = .init(value.cutoff)
        timeZone = value.timeZoneIdentifier; preparedAt = value.preparedAt
    }
    func value() throws -> ReviewedSubscriptionOwner {
        try .init(
            plan: plan.value(), original: original?.value(), basis: basis.value(),
            cutoff: cutoff.value(), timeZoneIdentifier: timeZone, preparedAt: preparedAt)
    }
}
