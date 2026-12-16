import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

enum MacRecordFile: Sendable {
    case csv(Set<EntityID<LedgerEvent>>)
    case records(Set<EntityID<LedgerEvent>>)
    case statement(EntityID<AccountUnit>, FinancialDate)

    var isPDF: Bool {
        if case .csv = self { return false }
        return true
    }

    func render(book: LedgerBook, locale: Locale) throws -> Data {
        switch self {
        case .csv(let ids):
            return try NativeRecordCSV.encode(ordered(ids, book: book).map(\.id), book: book).data
        case .records(let ids):
            let pdf = MacRecordPDF(book: book, locale: locale)
            return try pdf.records(ordered(ids, book: book))
        case .statement(let unit, let cutoff):
            let statement = try NativeRecordListing.statement(
                .init(spaceID: book.spaceID, id: unit), book: book, through: cutoff)
            return try MacRecordPDF(book: book, locale: locale).statement(statement, through: cutoff)
        }
    }

    private func ordered(_ ids: Set<EntityID<LedgerEvent>>, book: LedgerBook) throws -> [LedgerEvent] {
        let events = book.events.filter { $0.metadata.state.isActive && ids.contains($0.id) }
        guard !events.isEmpty, events.count == ids.count else { throw DomainValidationError.conflict }
        return events.sorted {
            ($0.dates.financialDate, $0.dates.recordedAt, $0.id.rawValue.uuidString)
                < ($1.dates.financialDate, $1.dates.recordedAt, $1.id.rawValue.uuidString)
        }
    }
}

private struct MacRecordPDF {
    let book: LedgerBook
    let locale: Locale
    let names: MacJournalNames
    let pages = MacPDFPages()

    init(book: LedgerBook, locale: Locale) {
        self.book = book
        self.locale = locale
        names = MacJournalNames(book)
    }

    func records(_ records: [LedgerEvent]) throws -> Data {
        pages.heading(String(localized: "Transactions", locale: locale))
        for event in records {
            try Task.checkCancellation()
            describe(event, movements: event.movements, parts: event.content.classifications)
            let tags = event.content.tagLinks.compactMap { link in
                book.catalog.tags.first { $0.id == link.tag.id }?.name
            }
            if !tags.isEmpty { pages.line(tags.joined(separator: ", ")) }
        }
        return try pages.render()
    }

    func statement(_ statement: NativeRecordListing.Statement, through cutoff: FinancialDate) throws -> Data {
        guard let account = names.accounts[statement.unit.id] else { throw DomainValidationError.conflict }
        pages.heading(account + " · " + statement.unit.currency.code)
        pages.line(day(statement.openingDate) + " – " + day(cutoff))
        pages.line(String(localized: "Opening balance", locale: locale) + "   " + amount(statement.opening))
        for line in statement.lines {
            try Task.checkCancellation()
            describe(line.event, movements: line.movements, parts: line.classifications)
            pages.line(String(localized: "Balance", locale: locale) + "   " + amount(line.balance))
        }
        pages.section(String(localized: "Closing balance", locale: locale) + "   " + amount(statement.closing))
        return try pages.render()
    }

    private func describe(_ event: LedgerEvent, movements: [AccountMovement], parts: [ClassificationSplit]) {
        let payee = event.components.compactMap(\.counterparty).first.flatMap { ref in
            book.catalog.counterparties.first { $0.id == ref.id }?.name
        }
        pages.section([day(event.dates.financialDate), payee].compactMap { $0 }.joined(separator: " · "))
        for movement in movements {
            let purpose = event.components.first { $0.id == movement.component.id }?.purpose
            let account = names.accounts[movement.accountUnit.id] ?? String(localized: "Account", locale: locale)
            pages.line(account + " · " + MacTransaction.name(purpose, locale: locale) + "   " + amount(movement.amount))
        }
        for original in NativeRecordListing.originalAmounts(in: event, for: movements) {
            pages.line(String(localized: "Original amount", locale: locale) + "   " + amount(original.amount))
        }
        for part in parts {
            let category =
                part.category.flatMap { names.categories[$0.id] }
                ?? String(localized: "Uncategorized", locale: locale)
            let name = [category, part.note].compactMap { $0 }.joined(separator: " · ")
            pages.line(String(localized: "Category", locale: locale) + " · " + name + "   " + amount(part.amount))
        }
        if let note = event.content.note, !note.isEmpty { pages.line(note) }
    }

    private func day(_ value: FinancialDate) -> String {
        MacFinancialDateText.label(value, locale: locale, calendar: locale.calendar)
            ?? NativePersonalAPIRecords.dateText(value)
    }

    private func amount(_ value: Money) -> String {
        let number =
            value.hasEntryPrecision
            ? LocalizedMoneyInput.text(value, locale: locale)
            : value.amount.canonicalString.replacingOccurrences(of: ".", with: locale.decimalSeparator ?? ".")
        return number + " " + value.currency.code
    }
}
