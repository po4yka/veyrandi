extension LedgerRestoreMapper {
    func template(_ value: EntryTemplate) throws -> EntryTemplate {
        let candidate = value.candidate, associations = value.details.associations
        return try .init(
            id: id(value.id), metadata: metadata(value.metadata), name: value.name, currency: value.currency,
            candidate: .init(
                purpose: candidate.purpose, accountUnit: candidate.accountUnit.map(reference), amount: candidate.amount,
                dates: candidate.dates, category: candidate.category.map(reference)),
            details: .init(
                note: value.details.note, excludedFromReports: value.details.excludedFromReports,
                associations: .init(
                    counterparty: associations.counterparty.map(reference),
                    tags: Set(associations.tags.map(reference)),
                    attachments: Set(associations.attachments.map(reference)),
                    contexts: Set(associations.contexts.map(reference)), place: associations.place.map(reference))))
    }
}
