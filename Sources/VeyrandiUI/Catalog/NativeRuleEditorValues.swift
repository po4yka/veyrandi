#if os(iOS)
    import Foundation
    import VeyrandiCore

    struct NativeRuleEditorValues {
        var conditions: [NativeRuleConditionInput]
        var category: ScopedReference<VeyrandiCore.Category>?
        var accountUnit: ScopedReference<AccountUnit>?
        var tags: Set<ScopedReference<Tag>>
        var excluded: Bool
        var rank: String
        var archived: Bool
        init(_ rule: ClassificationRule?) {
            conditions = rule?.conditions.map(NativeRuleConditionInput.init) ?? [.init()]
            category = rule?.action.category
            accountUnit = rule?.action.accountUnit
            tags = rule?.action.tags ?? []
            excluded = rule?.action.excludedFromReports ?? false
            rank = String(rule?.rank ?? 1)
            archived = rule?.metadata.state == .archived
        }
        var canReview: Bool {
            Int(rank.trimmingCharacters(in: .whitespacesAndNewlines)) != nil
                && (category != nil || accountUnit != nil || !tags.isEmpty || excluded)
        }
        func rule(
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
#endif
