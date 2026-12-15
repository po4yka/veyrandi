public import Foundation
public import VeyrandiCore

public struct NativeRuleEditorValues {
    public var conditions: [NativeRuleConditionInput]
    public var category: ScopedReference<VeyrandiCore.Category>?
    public var accountUnit: ScopedReference<AccountUnit>?
    public var tags: Set<ScopedReference<Tag>>
    public var excluded: Bool
    public var rank: String
    public var archived: Bool
    public init(_ rule: ClassificationRule?) {
        conditions = rule?.conditions.map(NativeRuleConditionInput.init) ?? [.init()]
        category = rule?.action.category
        accountUnit = rule?.action.accountUnit
        tags = rule?.action.tags ?? []
        excluded = rule?.action.excludedFromReports ?? false
        rank = String(rule?.rank ?? 1)
        archived = rule?.metadata.state == .archived
    }
    public var canReview: Bool {
        Int(rank.trimmingCharacters(in: .whitespacesAndNewlines)) != nil
            && (category != nil || accountUnit != nil || !tags.isEmpty || excluded)
    }
    public func rule(
        id: EntityID<ClassificationRule>, in book: LedgerBook, at instant: Date
    ) throws -> ClassificationRule {
        guard let rank = Int(rank.trimmingCharacters(in: .whitespacesAndNewlines)) else {
            throw DomainValidationError.invalidValue("rule rank")
        }
        let old = book.catalog.rules.first { $0.id == id }?.metadata
        let metadata = try RecordMetadata(
            spaceID: book.spaceID, revision: old?.revision ?? .initial, createdAt: old?.createdAt ?? instant,
            updatedAt: instant, state: archived ? .archived : .active)
        return try .init(
            id: id, metadata: metadata, rank: rank, conditions: conditions.map { try $0.condition() },
            action: .init(category: category, tags: tags, excludedFromReports: excluded, accountUnit: accountUnit))
    }
}
