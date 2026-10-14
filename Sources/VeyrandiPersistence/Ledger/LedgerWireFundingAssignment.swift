import Foundation
import VeyrandiCore

enum LedgerWireFundingSource: Codable {
    case pool, account(LedgerWireReference)
    init(_ value: FundingSource) {
        switch value {
        case .pool: self = .pool
        case .accountUnit(let reference): self = .account(.init(reference))
        }
    }
    func value() -> FundingSource {
        switch self {
        case .pool: .pool
        case .account(let reference): .accountUnit(reference.value())
        }
    }
}

struct LedgerWireFundingAllocation: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let target: LedgerWireReference
    let money: LedgerWireMoney
    let source: LedgerWireFundingSource
    let protected: Bool
    let estimate: LedgerWireMoney?
    let rate: LedgerWireRate?
    let start: LedgerWireDay?
    let end: LedgerWireDay?
    init(_ value: FundingAllocation) {
        id = value.id.rawValue; metadata = .init(value.metadata); target = .init(value.target)
        money = .init(value.assignment.money); source = .init(value.assignment.source)
        protected = value.assignment.protected; estimate = value.assignment.targetEstimate.map(LedgerWireMoney.init)
        rate = value.assignment.exchangeRate.map(LedgerWireRate.init)
        start = value.period.map { .init($0.start) }; end = value.period.map { .init($0.end) }
    }
    func value() throws -> FundingAllocation {
        let period: FinancialDateRange?
        switch (start, end) {
        case (nil, nil): period = nil
        case (.some(let start), .some(let end)): period = try .init(start: start.value(), end: end.value())
        default: throw LedgerPersistenceError.invalidArchive
        }
        return try .init(
            id: .init(id), metadata: metadata.value(), target: target.value(),
            assignment: .init(
                money: money.value(), source: source.value(), protected: protected,
                targetEstimate: estimate?.value(), exchangeRate: rate?.value()), period: period)
    }
}

/// Financial command provenance is encoded without importing another feature store's wire schema.
struct LedgerWireCalculationBasis: Codable {
    let space: UUID
    let principal: UUID
    let store: UUID
    let generation: UInt64
    let access: UInt64
    init(_ value: CalculationReadBasis) {
        space = value.spaceID.rawValue; principal = value.principal.rawValue; store = value.storeID
        generation = value.storeGeneration.rawValue; access = value.accessRevision.generation.rawValue
    }
    func value() throws -> CalculationReadBasis {
        try .init(
            spaceID: .init(space), principal: .init(principal), storeID: store,
            storeGeneration: .init(generation), accessRevision: .init(spaceID: .init(space), generation: .init(access)))
    }
}

struct LedgerWireReceivedAssignment: Codable {
    let basis: LedgerWireCalculationBasis
    let cutoff: LedgerWireDay
    let currency: String
    let allocation: LedgerWireFundingAllocation
    let timeZone: String
    init(_ value: ReceivedCashAssignment) {
        basis = .init(value.basis); cutoff = .init(value.cutoff); currency = value.currency.code
        allocation = .init(value.allocation); timeZone = value.timeZoneIdentifier
    }
    func value() throws -> ReceivedCashAssignment {
        try .init(
            basis: basis.value(), cutoff: cutoff.value(), currency: Currency(code: currency),
            allocation: allocation.value(), timeZoneIdentifier: timeZone)
    }
}
