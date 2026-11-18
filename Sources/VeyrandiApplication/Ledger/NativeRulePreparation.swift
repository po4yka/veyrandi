public import Foundation
public import VeyrandiCore

public enum NativeRulePreparation {
    /// These purposes can match the current native manual entry.
    public static let supportedPurposes: [ComponentPurpose] = [.expense, .income, .transferPrincipal]

    public static func prepare(
        _ value: ClassificationRule, read: FinancialEngineRead, deviceID: UUID, at instant: Date, operationID: UUID
    ) throws -> LedgerCommand {
        try value.metadata.require(spaceID: read.ledger.spaceID)
        for condition in value.conditions {
            if case .purpose(let purpose) = condition, !supportedPurposes.contains(purpose) {
                throw DomainValidationError.invalidValue("native rule purpose")
            }
        }
        let old = read.ledger.catalog.rules.first { $0.id == value.id }
        // An archived category is not offered for new records, so a rule can keep one but not take one.
        if let reference = value.action.category, old?.action.category != reference,
            read.ledger.catalog.categories.first(where: { $0.id == reference.id })?.metadata.state.isActive == false
        {
            throw DomainValidationError.invalidValue("rule category state")
        }
        let expected = try NativeCatalogCommandContext.revision(
            .rule(.init(spaceID: read.ledger.spaceID, id: value.id)), value.metadata, old?.metadata)
        let fields =
            try ["rule", value.id.rawValue.uuidString, String(value.rank)]
            + NativeCatalogCommandContext.fields(value.metadata)
            + value.conditions.flatMap(conditionFields) + [
                "action", value.action.category?.id.rawValue.uuidString ?? "",
                value.action.accountUnit?.id.rawValue.uuidString ?? "",
            ]
            + value.action.tags.map { $0.id.rawValue.uuidString }.sorted() + [String(value.action.excludedFromReports)]
        return try NativeCatalogCommandContext(
            read: read, deviceID: deviceID, instant: instant, operationID: operationID
        )
        .command(.rule(value), fields: fields, expected: expected)
    }

    private static func conditionFields(_ condition: RuleCondition) throws -> [String] {
        switch condition {
        case .account(let value): ["account", value.id.rawValue.uuidString]
        case .counterparty(let value): ["payee", value.id.rawValue.uuidString]
        case .currency(let value): ["currency", value.code]
        case .purpose(let value): ["purpose", value.rawValue]
        case .textContains(let text):
            if DomainText.label(text, maximumLength: 80) == text {
                ["payeeContains", text]
            } else {
                throw DomainValidationError.invalidValue("rule text")
            }
        }
    }
}
