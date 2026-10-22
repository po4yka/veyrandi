import Foundation
import VeyrandiCore

enum LedgerWireRuleCondition: Codable {
    case account(LedgerWireReference), currency(String), counterparty(LedgerWireReference)
    case purpose(String), textContains(String)

    init(_ value: RuleCondition) {
        switch value {
        case .account(let reference): self = .account(.init(reference))
        case .currency(let value): self = .currency(value.code)
        case .counterparty(let reference): self = .counterparty(.init(reference))
        case .purpose(let value): self = .purpose(value.rawValue)
        case .textContains(let text): self = .textContains(text)
        }
    }

    func value() throws -> RuleCondition {
        switch self {
        case .account(let reference): .account(reference.value())
        case .currency(let code): .currency(try Currency(code: code))
        case .counterparty(let reference): .counterparty(reference.value())
        case .purpose(let raw):
            if let purpose = ComponentPurpose(rawValue: raw) {
                .purpose(purpose)
            } else {
                throw LedgerPersistenceError.invalidArchive
            }
        case .textContains(let text): .textContains(text)
        }
    }
}

struct LedgerWireRule: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let rank: Int
    let conditions: [LedgerWireRuleCondition]
    let category: LedgerWireReference?
    let tags: [LedgerWireReference]
    let excluded: Bool
    let account: LedgerWireRuleAccount

    init(_ value: ClassificationRule) {
        id = value.id.rawValue; metadata = .init(value.metadata); rank = value.rank
        conditions = value.conditions.map(LedgerWireRuleCondition.init)
        category = value.action.category.map(LedgerWireReference.init)
        tags = value.action.tags.sorted { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }.map(
            LedgerWireReference.init)
        excluded = value.action.excludedFromReports
        account = .init(value.action.accountUnit)
    }

    func value() throws -> ClassificationRule {
        try .init(
            id: .init(id), metadata: metadata.value(), rank: rank, conditions: conditions.map { try $0.value() },
            action: .init(
                category: category?.value(), tags: Set(tags.map { $0.value() }), excludedFromReports: excluded,
                accountUnit: account.reference))
    }
}

enum LedgerWireRuleAccount: Codable {
    case unassigned, selected(LedgerWireReference)
    init(_ value: ScopedReference<AccountUnit>?) {
        if let value { self = .selected(.init(value)) } else { self = .unassigned }
    }
    var reference: ScopedReference<AccountUnit>? {
        switch self {
        case .unassigned: nil
        case .selected(let value): value.value()
        }
    }
}
