public import Foundation
public import VeyrandiCore

public enum NativeTemplateUse {
    /// Selection returns raw input only. The regular review and explicit Save own financial effects.
    public static func draft(
        _ value: EntryTemplate, in book: LedgerBook, date: FinancialDate, locale: Locale,
        defaults: NativeEntryDefaults? = nil
    ) throws -> NativeEntryDraft {
        guard value.metadata.spaceID == book.spaceID, book.catalog.templates.contains(value),
            value.metadata.state.isActive
        else { throw DomainValidationError.invalidState("unavailable template") }
        guard value.candidate.purpose == .expense || value.candidate.purpose == .income,
            value.details.associations.attachments.isEmpty, value.details.associations.contexts.isEmpty,
            value.details.associations.place == nil
        else {
            throw DomainValidationError.invalidState("unsupported template entry details")
        }
        var draft = NativeEntryDraft(
            spaceID: book.spaceID, date: date,
            kind: value.candidate.purpose == .income ? .income : .expense, inputLocaleIdentifier: locale.identifier)
        draft.source = value.candidate.accountUnit
        draft.amountCurrency = value.currency
        // A template without an account may be foreign to the next account, so its amount keeps its own currency.
        if value.candidate.accountUnit == nil { draft.foreignCurrency = value.currency }
        draft.namedTemplate = value
        draft.category = value.candidate.category
        draft.counterparty = value.details.associations.counterparty
        draft.tags = value.details.associations.tags
        draft.excludedFromReports = value.details.excludedFromReports
        draft.note = value.details.note ?? ""
        draft.amountText =
            value.candidate.amount.map { amount in
                amount.amount.decimalValue.formatted(
                    .number.locale(locale).grouping(.never)
                        .precision(.fractionLength(amount.currency.minorUnits)))
            } ?? ""
        if let defaults {
            switch defaults.selection(in: book) {
            case .available(let unit):
                draft = try draft.selectingSource(.init(spaceID: book.spaceID, id: unit.id), in: book)
            case .unavailable: draft.source = nil
            case .unassigned: break
            }
        }
        return draft
    }
}
