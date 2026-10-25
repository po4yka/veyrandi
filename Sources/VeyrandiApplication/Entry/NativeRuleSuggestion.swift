import Foundation
public import VeyrandiCore

public enum NativeRuleSuggestion: Hashable, Sendable {
    case none
    case suggested(RuleAction)
    case conflict
    case unavailable

    public static func resolve(_ draft: NativeEntryDraft, in book: LedgerBook) throws -> Self {
        guard draft.spaceID == book.spaceID else { throw DomainValidationError.scopeMismatch }
        guard draft.original == nil, draft.prepared == nil else { return .none }
        try draft.source?.require(spaceID: book.spaceID)
        try draft.counterparty?.require(spaceID: book.spaceID)
        let payee = book.catalog.counterparties.first { $0.id == draft.counterparty?.id }
        if draft.counterparty != nil, payee?.metadata.state.isActive != true { return .unavailable }
        let matched = try effectiveRules(draft, in: book)
        do {
            guard let action = try ClassificationRule.resolveMatched(matched) else { return .none }
            guard available(action, draft: draft, book: book) else { return .unavailable }
            return .suggested(action)
        } catch DomainValidationError.conflict {
            return .conflict
        }
    }

    public static func effectiveRules(_ draft: NativeEntryDraft, in book: LedgerBook) throws -> [ClassificationRule] {
        guard draft.spaceID == book.spaceID else { throw DomainValidationError.scopeMismatch }
        guard draft.original == nil, draft.prepared == nil else { return [] }
        try draft.source?.require(spaceID: book.spaceID)
        try draft.counterparty?.require(spaceID: book.spaceID)
        let unit = book.units.first { $0.id == draft.source?.id }
        let payee = book.catalog.counterparties.first { $0.id == draft.counterparty?.id }
        let matched = book.catalog.rules.filter { rule in
            rule.metadata.state.isActive
                && rule.conditions.allSatisfy {
                    matches($0, draft: draft, unit: unit, payee: payee)
                }
        }
        guard let rank = matched.map(\.rank).min() else { return [] }
        return matched.filter { $0.rank == rank }.sorted { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }
    }

    public static func applying(to draft: NativeEntryDraft, in book: LedgerBook) throws -> NativeEntryDraft {
        guard case .suggested(let action) = try resolve(draft, in: book) else { throw DomainValidationError.conflict }
        var result = draft
        if let accountUnit = action.accountUnit {
            let previous = book.units.first { $0.id == draft.source?.id }
            let next = book.units.first { $0.id == accountUnit.id }
            if previous?.currency != next?.currency {
                result.amountText = ""; result.receivedText = ""; result.feeText = ""; result.rateText = ""
            }
            result.source = accountUnit
        }
        if let category = action.category { result.category = category }
        result.tags.formUnion(action.tags)
        result.excludedFromReports = result.excludedFromReports || action.excludedFromReports
        result.ruleChoiceConfirmed = true
        return result
    }

    private static func matches(
        _ condition: RuleCondition, draft: NativeEntryDraft, unit: AccountUnit?, payee: Counterparty?
    ) -> Bool {
        switch condition {
        case .account(let reference): unit?.account == reference
        case .currency(let value): unit?.currency == value
        case .counterparty(let reference): draft.counterparty == reference
        case .purpose(let value): purpose(draft.kind) == value
        case .textContains(let text):
            payee?.name.range(
                of: text, options: [.caseInsensitive, .diacriticInsensitive], locale: .init(identifier: "en_US_POSIX"))
                != nil
        }
    }

    private static func available(_ action: RuleAction, draft: NativeEntryDraft, book: LedgerBook) -> Bool {
        if let reference = action.accountUnit {
            guard let unit = book.units.first(where: { $0.id == reference.id }), unit.metadata.state.isActive,
                book.accounts.contains(where: { $0.id == unit.account.id && $0.metadata.state.isActive })
            else { return false }
        }
        if let reference = action.category {
            guard let category = book.catalog.categories.first(where: { $0.id == reference.id }),
                category.metadata.state.isActive,
                category.applicability.permits(
                    draft.kind == .transfer ? .fee : purpose(draft.kind),
                    direction: draft.kind == .income ? .incoming : .outgoing)
            else { return false }
        }
        return action.tags.allSatisfy { reference in
            book.catalog.tags.contains { $0.id == reference.id && $0.metadata.state.isActive }
        }
    }

    private static func purpose(_ kind: NativeEntryKind) -> ComponentPurpose {
        switch kind {
        case .expense: .expense
        case .income: .income
        case .transfer: .transferPrincipal
        }
    }
}
