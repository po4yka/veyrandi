public import Foundation

/// One delivered spreadsheet file.
public struct NativeSpreadsheetDelivered: Hashable, Sendable, Codable {
    public let fileName: String
    public let rows: Int
    public let deliveredAt: Date
}

/// Spreadsheet delivery to a folder that the person picks in Files, such as a folder of iCloud Drive that a
/// spreadsheet app opens. No account and no network of the app: the file provider owns the copy. Each period has
/// one stable file, so a second delivery replaces it instead of making another copy. The file name ends with a
/// short mark of the book, so two books with one name never write the same file.
public enum NativeSpreadsheetDelivery {
    public static func csv(_ rows: [NativePersonalAPIRecord]) -> Data {
        let titles = ["Date", "Kind", "Amount", "Currency", "Account", "Category", "Note"]
        let header = NativeCSVCell.row(titles.map { .scalar($0) })
        let lines = rows.map { row in
            NativeCSVCell.row([
                .scalar(row.date), .scalar(row.kind), .scalar(row.amount), .scalar(row.currency), .text(row.account),
                .text(row.category ?? ""), .text(row.note ?? ""),
            ])
        }
        return NativeCSVCell.byteOrderMark + Data(([header] + lines).joined(separator: "\n").appending("\n").utf8)
    }

    /// Writes the file, reads it back, and returns the delivery only when the bytes match.
    public static func deliver(
        _ rows: [NativePersonalAPIRecord], book: (name: String, id: UUID), period: String, to folder: URL,
        at instant: Date
    ) throws -> NativeSpreadsheetDelivered {
        let name = fileName(space: book.name, book: book.id, period: period)
        let url = folder.appending(path: name)
        let bytes = csv(rows)
        try bytes.write(to: url, options: .atomic)
        guard try Data(contentsOf: url) == bytes else { throw CocoaError(.fileWriteUnknown) }
        return .init(fileName: name, rows: rows.count, deliveredAt: instant)
    }

    static func fileName(space: String, book: UUID, period: String) -> String {
        let unsafe = CharacterSet(charactersIn: "/\\:?*\"<>|").union(.controlCharacters)
        let clean = { (text: String) in
            String(text.unicodeScalars.map { unsafe.contains($0) ? "-" : Character($0) }).prefix(60)
                .trimmingCharacters(in: CharacterSet(charactersIn: ". "))
        }
        return "Veyrandi \(clean(space)) \(clean(period)) \(book.uuidString.prefix(4)).csv"
    }
}
