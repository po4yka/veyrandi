#if os(iOS)
    import CoreTransferable
    import Foundation
    import UIKit
    import UniformTypeIdentifiers
    import VeyrandiApplication
    import VeyrandiCore

    /// A plain A4 PDF of rows: a title, then label and value pairs. It is built only when the person shares it.
    struct NativePDFDocument: Transferable {
        struct Row: Hashable {
            let label: String
            let value: String
        }

        let fileName: String
        let title: String
        let subtitle: String
        let rows: [Row]

        static var transferRepresentation: some TransferRepresentation {
            FileRepresentation(exportedContentType: .pdf) { document in
                let url = FileManager.default.temporaryDirectory.appending(path: document.fileName + ".pdf")
                try document.data().write(to: url, options: .atomic)
                return SentTransferredFile(url)
            }
        }

        func data() -> Data {
            let page = CGRect(x: 0, y: 0, width: 595, height: 842)
            let margin: CGFloat = 48
            let width = page.width - margin * 2
            let titleFont = UIFont.preferredFont(forTextStyle: .title2)
            let bodyFont = UIFont.preferredFont(forTextStyle: .body)
            let captionFont = UIFont.preferredFont(forTextStyle: .footnote)
            return UIGraphicsPDFRenderer(bounds: page).pdfData { context in
                var y = page.height
                func newPage() {
                    context.beginPage(); y = margin
                }
                func draw(_ text: String, font: UIFont, x: CGFloat, width: CGFloat, alignment: NSTextAlignment) -> CGFloat {
                    let style = NSMutableParagraphStyle(); style.alignment = alignment
                    let value = NSAttributedString(
                        string: text, attributes: [.font: font, .paragraphStyle: style, .foregroundColor: UIColor.black])
                    let height = ceil(
                        value.boundingRect(
                            with: CGSize(width: width, height: .greatestFiniteMagnitude),
                            options: [.usesLineFragmentOrigin], context: nil
                        ).height)
                    value.draw(with: CGRect(x: x, y: y, width: width, height: height), options: [.usesLineFragmentOrigin], context: nil)
                    return height
                }
                newPage()
                y += draw(title, font: titleFont, x: margin, width: width, alignment: .natural) + 4
                y += draw(subtitle, font: captionFont, x: margin, width: width, alignment: .natural) + 16
                for row in rows {
                    if y > page.height - margin - 40 { newPage() }
                    let left = draw(row.label, font: bodyFont, x: margin, width: width * 0.62, alignment: .natural)
                    let right = draw(
                        row.value, font: bodyFont, x: margin + width * 0.64, width: width * 0.36, alignment: .right)
                    y += max(left, right) + 8
                }
            }
        }
    }

    extension NativePDFDocument {
        /// The statement of one account unit, from its opening to today.
        static func statement(
            _ statement: NativeRecordListing.Statement, accountName: String, through: FinancialDate, locale: Locale
        ) -> Self {
            let text = Localizer(locale: locale)
            func day(_ date: FinancialDate) -> String {
                NativeFinancialDay.display(date).map { $0.formatted(.dateTime.locale(locale).day().month().year()) }
                    ?? ""
            }
            var rows = [Row(label: text("Opening balance") + " · " + day(statement.openingDate), value: text.money(statement.opening))]
            rows += statement.lines.map { line in
                Row(
                    label: day(line.event.dates.financialDate) + " · " + (line.event.content.note ?? text("Record")),
                    value: text.money(line.amount) + "\n" + text.money(line.balance))
            }
            rows.append(Row(label: text("Balance"), value: text.money(statement.closing)))
            return .init(
                fileName: accountName + " " + statement.unit.currency.code,
                title: accountName + " · " + statement.unit.currency.code,
                subtitle: day(statement.openingDate) + " – " + day(through), rows: rows)
        }
    }

    extension NativePDFDocument {
        /// One record: its date, each account amount, payee, category, tags and note.
        static func record(_ event: LedgerEvent, book: LedgerBook, locale: Locale) -> Self {
            let text = Localizer(locale: locale)
            let day =
                NativeFinancialDay.display(event.dates.financialDate)
                .map { $0.formatted(.dateTime.locale(locale).day().month().year()) } ?? ""
            var rows: [Row] = []
            for movement in event.movements {
                let unit = book.units.first { $0.id == movement.accountUnit.id }
                let account = unit.flatMap { unit in book.accounts.first { $0.id == unit.account.id } }
                rows.append(.init(label: account?.name ?? text("Account"), value: text.money(movement.amount)))
            }
            if let payee = event.components.compactMap(\.counterparty).first.flatMap({ reference in
                book.catalog.counterparties.first { $0.id == reference.id }?.name
            }) {
                rows.append(.init(label: text("Payee"), value: payee))
            }
            let categories = event.content.classifications.compactMap(\.category).compactMap { reference in
                book.catalog.categories.first { $0.id == reference.id }?.name
            }
            if !categories.isEmpty { rows.append(.init(label: text("Category"), value: categories.joined(separator: ", "))) }
            let tags = event.content.tagLinks.compactMap { link in book.catalog.tags.first { $0.id == link.tag.id }?.name }
            if !tags.isEmpty { rows.append(.init(label: text("Tags"), value: tags.joined(separator: ", "))) }
            if let note = event.content.note, !note.isEmpty { rows.append(.init(label: text("Note"), value: note)) }
            let title = event.content.note.flatMap { $0.isEmpty ? nil : $0 } ?? text("Record")
            return .init(fileName: title + " " + day, title: title, subtitle: day, rows: rows)
        }
    }

    /// A CSV file that is written only when the person shares it.
    struct NativeCSVDocument: Transferable {
        let fileName: String
        let text: String

        static var transferRepresentation: some TransferRepresentation {
            FileRepresentation(exportedContentType: .commaSeparatedText) { document in
                let url = FileManager.default.temporaryDirectory.appending(path: document.fileName + ".csv")
                try Data(document.text.utf8).write(to: url, options: .atomic)
                return SentTransferredFile(url)
            }
        }
    }
#endif
