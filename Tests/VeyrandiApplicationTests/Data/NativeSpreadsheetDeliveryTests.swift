import Foundation
import Testing
import VeyrandiApplication

@Suite("Spreadsheet destination in a folder that the person picks")
struct NativeSpreadsheetDeliveryTests {
    private let folder = FileManager.default.temporaryDirectory.appending(path: "sheets-\(UUID().uuidString)")
    private let book = UUID()
    private let row = NativePersonalAPIRecord(
        id: "1", date: "2026-11-02", kind: "expense", amount: "-12.5", currency: "EUR", account: "Synthetic bank",
        category: nil, note: "=SUM(A1)")

    @Test("The CSV quotes each cell and keeps a note from starting a formula")
    func csv() {
        let text = String(bytes: NativeSpreadsheetDelivery.csv([row]), encoding: .utf8) ?? ""
        let lines = text.split(separator: "\n")
        #expect(lines.first == "\"Date\",\"Kind\",\"Amount\",\"Currency\",\"Account\",\"Category\",\"Note\"")
        let expected = #""2026-11-02","expense","-12.5","EUR","[text] Synthetic bank","","[text] =SUM(A1)""#
        #expect(lines.last.map(String.init) == expected)
    }

    @Test("A second delivery of the same period replaces one stable file and checks what it wrote")
    func stableCopy() throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let first = try NativeSpreadsheetDelivery.deliver(
            [row], book: ("Home", book), period: "2026-11", to: folder, at: Date(timeIntervalSince1970: 1))
        let second = try NativeSpreadsheetDelivery.deliver(
            [row, row], book: ("Home", book), period: "2026-11", to: folder,
            at: Date(timeIntervalSince1970: 2))
        #expect(first.fileName == second.fileName)
        #expect(second.rows == 2)
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path) == [second.fileName])
        let written = try Data(contentsOf: folder.appending(path: second.fileName))
        #expect(written == NativeSpreadsheetDelivery.csv([row, row]))
    }

    @Test("Two books with one name write two files")
    func sameName() throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let other = try #require(UUID(uuidString: "F00D0000-0000-4000-8000-000000000001"))
        let mine = try #require(UUID(uuidString: "F00D0000-0000-4000-8000-000000000002"))
        let first = try NativeSpreadsheetDelivery.deliver(
            [row], book: ("Home", mine), period: "2026-11", to: folder, at: Date())
        let second = try NativeSpreadsheetDelivery.deliver(
            [row, row], book: ("Home", other), period: "2026-11", to: folder, at: Date())
        #expect(first.fileName != second.fileName)
        let secondFile = try Data(contentsOf: folder.appending(path: second.fileName))
        #expect(secondFile == NativeSpreadsheetDelivery.csv([row, row]))
        #expect(try Data(contentsOf: folder.appending(path: first.fileName)) == NativeSpreadsheetDelivery.csv([row]))
    }

    @Test("A name with a path character stays inside the folder")
    func safeName() throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let delivered = try NativeSpreadsheetDelivery.deliver(
            [row], book: ("../Home/x" + String(repeating: "👨‍👩‍👧‍👦", count: 60), book),
            period: "2026-11", to: folder, at: Date())
        #expect(!delivered.fileName.contains("/"))
        #expect(delivered.fileName.utf8.count <= 255)
        #expect(FileManager.default.fileExists(atPath: folder.appending(path: delivered.fileName).path))
    }
}
