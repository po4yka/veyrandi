import Foundation
import VeyrandiCore

struct LedgerWireFundingReassignment: Codable {
    let use: UUID, destination: UUID
    init(_ value: FundingReassignment) { use = value.use.rawValue; destination = value.destination.rawValue }
    var value: FundingReassignment { .init(use: .init(use), destination: .init(destination)) }
}

struct LedgerWireReviewedProposal: Codable {
    let basis: LedgerWireCalculationBasis
    let cutoff: LedgerWireDay
    let currency: String
    let allocations: [LedgerWireFundingAllocation]
    let timeZone: String
    init(_ value: ReviewedFundingProposal) {
        basis = .init(value.basis); cutoff = .init(value.cutoff); currency = value.currency.code
        allocations = value.allocations.map(LedgerWireFundingAllocation.init); timeZone = value.timeZoneIdentifier
    }
    func value() throws -> ReviewedFundingProposal {
        try .init(
            basis: basis.value(), cutoff: cutoff.value(), currency: Currency(code: currency),
            allocations: allocations.map { try $0.value() }, timeZoneIdentifier: timeZone)
    }
}

struct LedgerWireReviewedMove: Codable {
    let basis: LedgerWireCalculationBasis
    let cutoff: LedgerWireDay
    let currency: String
    let sourceBudget: LedgerWireReference, sourcePeriod: LedgerWireReference
    let destinationBudget: LedgerWireReference, destinationPeriod: LedgerWireReference
    let use: LedgerWireFundingUse
    let destination: LedgerWireFundingAllocation
    let timeZone: String
    init(_ value: ReviewedFundingMove) {
        basis = .init(value.basis); cutoff = .init(value.cutoff); currency = value.currency.code
        sourceBudget = .init(value.sourceBudget); sourcePeriod = .init(value.sourcePeriod)
        destinationBudget = .init(value.destinationBudget); destinationPeriod = .init(value.destinationPeriod)
        use = .init(value.use); destination = .init(value.destination); timeZone = value.timeZoneIdentifier
    }
    func value() throws -> ReviewedFundingMove {
        try .init(
            basis: basis.value(), cutoff: cutoff.value(), currency: Currency(code: currency),
            sourceBudget: sourceBudget.value(), sourcePeriod: sourcePeriod.value(),
            destinationBudget: destinationBudget.value(), destinationPeriod: destinationPeriod.value(),
            use: use.value(), destination: destination.value(), timeZoneIdentifier: timeZone)
    }
}
