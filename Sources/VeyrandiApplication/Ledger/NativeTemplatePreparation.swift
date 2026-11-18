public import Foundation
public import VeyrandiCore

public enum NativeTemplatePreparation {
    public static func prepare(
        _ value: EntryTemplate, read: FinancialEngineRead, deviceID: UUID, at instant: Date, operationID: UUID
    ) throws -> LedgerCommand {
        try value.metadata.require(spaceID: read.ledger.spaceID)
        guard DomainText.label(value.name, maximumLength: 40) == value.name,
            let purpose = value.candidate.purpose, purpose == .expense || purpose == .income
        else {
            throw DomainValidationError.invalidValue("template fields")
        }
        try NativeCatalogCommandContext.requireName(
            value.name, others: read.ledger.catalog.templates.filter { $0.id != value.id }.map(\.name))
        if let amount = value.candidate.amount { try amount.requirePositive(); try amount.requireEntryPrecision() }
        let old = read.ledger.catalog.templates.first { $0.id == value.id }
        if let reference = value.candidate.category {
            // An archived category is not offered for new records, so a template can keep one but not take one.
            guard let category = read.ledger.catalog.categories.first(where: { $0.id == reference.id }),
                category.metadata.state.isActive || old?.candidate.category == reference,
                category.applicability.permits(
                    purpose,
                    direction: value.candidate.purpose == .income ? .incoming : .outgoing)
            else {
                throw DomainValidationError.invalidValue("template category applicability")
            }
        }
        let expected = try NativeCatalogCommandContext.revision(
            .template(.init(spaceID: read.ledger.spaceID, id: value.id)), value.metadata, old?.metadata)
        return try NativeCatalogCommandContext(
            read: read, deviceID: deviceID, instant: instant, operationID: operationID
        )
        .command(.template(value), fields: NativeTemplateFingerprint.fields(value), expected: expected)
    }
}
