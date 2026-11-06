public import Foundation
public import VeyrandiCore

/// Fills the template editor from a draft or a record. Nothing is stored until the person names and saves it.
public enum NativeTemplateSeed {
    /// The editor asks for the name, so this one is never stored.
    private static let unsavedName = "Template"

    public static func template(
        from draft: NativeEntryDraft, amount: Money?, in book: LedgerBook, at instant: Date
    ) throws -> EntryTemplate? {
        guard draft.kind == .expense || draft.kind == .income,
            let currency = draft.foreignCurrency ?? book.units.first(where: { $0.id == draft.source?.id })?.currency
                ?? draft.amountCurrency
        else { return nil }
        return try .init(
            metadata: RecordMetadata(spaceID: book.spaceID, createdAt: instant), name: unsavedName, currency: currency,
            candidate: .init(
                // Core requires a template account in the template currency, so a foreign amount names no account.
                purpose: draft.kind.purpose, accountUnit: draft.foreignCurrency == nil ? draft.source : nil,
                amount: amount, category: draft.category),
            details: .init(
                note: draft.note.isEmpty ? nil : draft.note, excludedFromReports: draft.excludedFromReports,
                associations: .init(counterparty: draft.counterparty, tags: draft.tags)))
    }

    public static func template(
        from event: LedgerEvent, in book: LedgerBook, at instant: Date
    ) throws -> EntryTemplate? {
        guard event.isEditableInEntryForm, let principal = event.components.first(where: { $0.purpose != .fee }) else {
            return nil
        }
        return try template(
            from: .editing(event, book: book), amount: principal.amount, in: book, at: instant)
    }
}
