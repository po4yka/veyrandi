#if os(iOS)
    import CoreTransferable
    import Foundation
    import SwiftUI
    import UIKit
    import UniformTypeIdentifiers
    import VeyrandiApplication
    import VeyrandiCore

    struct NativePDFDocument: Transferable {
        struct Row: Hashable, Sendable {
            let label: String
            let value: String
        }

        let title: String
        let request: NativeRecordExport
        let content: @Sendable (LedgerBook) throws -> (title: String, subtitle: String, rows: [Row])

        static var transferRepresentation: some TransferRepresentation {
            DataRepresentation(exportedContentType: .pdf) { (document: Self) in
                try await document.request.prepare { try document.data(book: $0) }
            }
            .suggestedFileName { $0.title + ".pdf" }
        }

        private func data(book: LedgerBook) throws -> Data {
            let (title, subtitle, rows) = try content(book)
            let page = CGRect(x: 0, y: 0, width: 595, height: 842)
            let margin: CGFloat = 48
            let width = page.width - margin * 2
            let titleFont = UIFont.preferredFont(forTextStyle: .title2)
            let bodyFont = UIFont.preferredFont(forTextStyle: .body)
            let captionFont = UIFont.preferredFont(forTextStyle: .footnote)
            return UIGraphicsPDFRenderer(bounds: page).pdfData { context in
                var top = page.height
                func newPage() {
                    context.beginPage(); top = margin
                }
                func draw(_ text: String, font: UIFont, left: CGFloat, width: CGFloat, alignment: NSTextAlignment)
                    -> CGFloat
                {
                    let style = NSMutableParagraphStyle(); style.alignment = alignment
                    let value = NSAttributedString(
                        string: text,
                        attributes: [.font: font, .paragraphStyle: style, .foregroundColor: UIColor.black])
                    let height = ceil(
                        value.boundingRect(
                            with: CGSize(width: width, height: .greatestFiniteMagnitude),
                            options: [.usesLineFragmentOrigin], context: nil
                        ).height)
                    value.draw(
                        with: CGRect(x: left, y: top, width: width, height: height), options: [.usesLineFragmentOrigin],
                        context: nil)
                    return height
                }
                newPage()
                top += draw(title, font: titleFont, left: margin, width: width, alignment: .natural) + 4
                top += draw(subtitle, font: captionFont, left: margin, width: width, alignment: .natural) + 16
                for row in rows {
                    if top > page.height - margin - 40 { newPage() }
                    let labelHeight = draw(
                        row.label, font: bodyFont, left: margin, width: width * 0.62, alignment: .natural)
                    let valueHeight = draw(
                        row.value, font: bodyFont, left: margin + width * 0.64, width: width * 0.36, alignment: .right)
                    top += max(labelHeight, valueHeight) + 8
                }
            }
        }
    }

    extension NativePDFDocument {
        static func statement(
            _ id: EntityID<AccountUnit>, request: NativeRecordExport, through: FinancialDate, locale: Locale
        ) -> Self {
            .init(title: Localizer(locale: locale)("Statement PDF"), request: request) { book in
                let statement = try NativeRecordListing.statement(
                    .init(spaceID: book.spaceID, id: id), book: book, through: through)
                guard let account = book.accounts.first(where: { $0.id == statement.unit.account.id }) else {
                    throw DomainValidationError.conflict
                }
                let title = account.name + " · " + statement.unit.currency.code
                let content = statementContent(statement, book: book, through: through, locale: locale)
                return (title, content.subtitle, content.rows)
            }
        }

        private static func statementContent(
            _ statement: NativeRecordListing.Statement, book: LedgerBook, through: FinancialDate, locale: Locale
        ) -> (subtitle: String, rows: [Row]) {
            let text = Localizer(locale: locale)
            func day(_ date: FinancialDate) -> String {
                NativeFinancialDay.display(date).map { $0.formatted(.dateTime.shown(in: locale).day().month().year()) }
                    ?? ""
            }
            var rows = [
                Row(
                    label: text("Opening balance") + " · " + day(statement.openingDate),
                    value: text.money(statement.opening))
            ]
            for line in statement.lines {
                let event = line.event
                rows.append(
                    Row(
                        label: day(event.dates.financialDate) + " · " + (event.content.note ?? text("Record")),
                        value: text.money(line.amount) + "\n" + text.money(line.balance)))
                if line.movements.count > 1 {
                    for movement in line.movements {
                        let purpose = event.components.first { $0.id == movement.component.id }?.purpose
                        rows.append(.init(label: label(purpose, text: text), value: text.money(movement.amount)))
                    }
                }
                rows += originalAmounts(in: event, for: line.movements, text: text)
                rows += classifications(line.classifications, book: book, text: text)
            }
            rows.append(Row(label: text("Balance"), value: text.money(statement.closing)))
            return (day(statement.openingDate) + " – " + day(through), rows)
        }
    }

    extension NativePDFDocument {
        static func record(_ id: EntityID<LedgerEvent>, request: NativeRecordExport, locale: Locale) -> Self {
            .init(title: Localizer(locale: locale)("Record"), request: request) { book in
                guard let event = book.event(id: id), event.metadata.state.isActive else {
                    throw DomainValidationError.conflict
                }
                return recordContent(event, book: book, locale: locale)
            }
        }

        private static func label(_ purpose: ComponentPurpose?, text: Localizer) -> String {
            switch purpose {
            case .fee: text("Fee")
            case .transferPrincipal: text("Transfer")
            default: text("Record")
            }
        }

        private static func originalAmounts(
            in event: LedgerEvent, for movements: [AccountMovement], text: Localizer
        ) -> [Row] {
            NativeRecordListing.originalAmounts(in: event, for: movements).map { component in
                let name = text(String.LocalizationValue(component.purpose.nativeTitle))
                return Row(label: name + " · " + text("Original amount"), value: text.capitalAmount(component.amount))
            }
        }

        private static func classifications(
            _ parts: [ClassificationSplit], book: LedgerBook, text: Localizer
        ) -> [Row] {
            parts.map { part in
                let category = part.category.flatMap { reference in
                    book.catalog.categories.first { $0.id == reference.id }?.name
                }
                let name = category ?? text("No category")
                return .init(label: name + (part.note.map { " · " + $0 } ?? ""), value: text.money(part.amount))
            }
        }

        private static func recordContent(_ event: LedgerEvent, book: LedgerBook, locale: Locale)
            -> (title: String, subtitle: String, rows: [Row])
        {
            let text = Localizer(locale: locale)
            let day =
                NativeFinancialDay.display(event.dates.financialDate)
                .map { $0.formatted(.dateTime.shown(in: locale).day().month().year()) } ?? ""
            var rows: [Row] = []
            for movement in event.movements {
                let unit = book.units.first { $0.id == movement.accountUnit.id }
                let account = unit.flatMap { unit in book.accounts.first { $0.id == unit.account.id } }
                let purpose = event.components.first { $0.id == movement.component.id }?.purpose
                let name = account?.name ?? text("Account")
                let caption =
                    purpose == .fee || purpose == .transferPrincipal ? name + " · " + label(purpose, text: text) : name
                rows.append(.init(label: caption, value: text.money(movement.amount)))
            }
            rows += originalAmounts(in: event, for: event.movements, text: text)
            if let payee = event.components.compactMap(\.counterparty).first.flatMap({ reference in
                book.catalog.counterparties.first { $0.id == reference.id }?.name
            }) {
                rows.append(.init(label: text("Payee"), value: payee))
            }
            rows += classifications(event.content.classifications, book: book, text: text)
            let tags = event.content.tagLinks.compactMap { link in
                book.catalog.tags.first { $0.id == link.tag.id }?.name
            }
            if !tags.isEmpty { rows.append(.init(label: text("Tags"), value: tags.joined(separator: ", "))) }
            if let note = event.content.note, !note.isEmpty { rows.append(.init(label: text("Note"), value: note)) }
            let title = event.content.note.flatMap { $0.isEmpty ? nil : $0 } ?? text("Record")
            return (title, day, rows)
        }
    }

    struct NativeCSVDocument: Transferable {
        let fileName: String
        let records: [EntityID<LedgerEvent>]
        let request: NativeRecordExport

        static var transferRepresentation: some TransferRepresentation {
            DataRepresentation(exportedContentType: .commaSeparatedText) { (document: Self) in
                try await document.request.prepare { try NativeRecordCSV.encode(document.records, book: $0).data }
            }
            .suggestedFileName { $0.fileName + ".csv" }
        }
    }
#endif
