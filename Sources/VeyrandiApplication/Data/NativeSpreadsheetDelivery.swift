public import Foundation
public import VeyrandiCore

public struct NativeSpreadsheetDelivered: Hashable, Sendable, Codable {
    public let fileName: String
    public let rows: Int
    public let deliveredAt: Date
}

public enum NativeSpreadsheetDelivery {
    public static func exportRows(
        in book: LedgerBook, from start: FinancialDate, through end: FinancialDate, access: any NativeSpaceAccessStore,
        at instant: Date
    ) throws -> [NativePersonalAPIRecord] {
        try access.require(.export, spaceID: book.spaceID, at: instant)
        return NativePersonalAPIRecords.rows(in: book, from: start, through: end)
    }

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
            var part = String(text.unicodeScalars.map { unsafe.contains($0) ? "-" : Character($0) }).prefix(60)
                .trimmingCharacters(in: CharacterSet(charactersIn: ". "))
            while part.utf8.count > 100 { part.removeLast() }
            return part
        }
        return "Veyrandi \(clean(space)) \(clean(period)) \(book.uuidString).csv"
    }
}
