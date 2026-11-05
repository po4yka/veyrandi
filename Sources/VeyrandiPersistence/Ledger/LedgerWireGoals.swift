import Foundation
import VeyrandiCore

enum LedgerWireContributionPolicy: Codable {
    case manual, fixed(LedgerWireMoney), topUp, amountByDate(LedgerWireDay), recurring(LedgerWireReference),
        recurringContribution(LedgerWireMoney, Int)
    init(_ value: ContributionPolicy) {
        switch value {
        case .manual: self = .manual
        case .fixed(let money): self = .fixed(.init(money))
        case .topUp: self = .topUp
        case .amountByDate(let day): self = .amountByDate(.init(day))
        case .recurring(let reference): self = .recurring(.init(reference))
        case .recurringContribution(let money, let every): self = .recurringContribution(.init(money), every)
        }
    }
    func value() throws -> ContributionPolicy {
        switch self {
        case .manual: .manual
        case .fixed(let money): try .fixed(money.value())
        case .topUp: .topUp
        case .amountByDate(let day): try .amountByDate(day.value())
        case .recurring(let reference): .recurring(reference.value())
        case .recurringContribution(let money, let every): try .recurringContribution(money.value(), everyCycles: every)
        }
    }
}

struct LedgerWireFundingTarget: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let name: String
    let purpose: String
    let target: LedgerWireMoney?
    let policy: LedgerWireContributionPolicy
    let priority: Int
    let reserve: LedgerWireMoney?
    init(_ value: FundingTarget) {
        id = value.id.rawValue; metadata = .init(value.metadata); name = value.name
        purpose = value.definition.purpose.rawValue; target = value.definition.target.map(LedgerWireMoney.init)
        policy = .init(value.definition.policy); priority = value.definition.priority
        reserve = value.definition.minimumReserve.map(LedgerWireMoney.init)
    }
    func value() throws -> FundingTarget {
        guard let purpose = FundingPurpose(rawValue: purpose) else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            id: .init(id), metadata: metadata.value(), name: name,
            definition: .init(
                purpose: purpose, target: target?.value(), policy: policy.value(), priority: priority,
                minimumReserve: reserve?.value()))
    }
}

struct LedgerWireGoal: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let target: LedgerWireReference
    let account: LedgerWireReference?
    let image: LedgerWireReference?
    init(_ value: SavingsGoal) {
        id = value.id.rawValue; metadata = .init(value.metadata); target = .init(value.target)
        account = value.account.map(LedgerWireReference.init); image = value.image.map(LedgerWireReference.init)
    }
    func value() throws -> SavingsGoal {
        try .init(
            id: .init(id), metadata: metadata.value(), target: target.value(),
            account: account?.value(), image: image?.value())
    }
}
