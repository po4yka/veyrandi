import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@Suite("Personal data API rows and the grant file")
struct NativePersonalAPIRowsAndFileTests {
    @Test("A row names the category of its record")
    func categoryOfARecord() throws {
        let fixture = try NativeRecordFixture()
        let book = try fixture.book([
            try fixture.event(.expense, "10", category: fixture.food), try fixture.event(.income, "50"),
        ])
        let rows = NativePersonalAPIRecords.rows(in: book, from: fixture.day, through: fixture.day)
        #expect(Set(rows.map(\.category)) == ["Food", nil])
        #expect(rows.first { $0.amount == "-10" }?.category == "Food")
        let csv = try NativeRecordCSV.encode(from: fixture.day, through: fixture.day, book: book)
        let text = try #require(String(bytes: csv.data, encoding: .utf8))
        #expect(text.contains(#""Date","Kind","Amount","Currency","Account","Category","Note","Payee""#))
        #expect(text.contains("Food"))
    }

    @Test("The grant file stays out of device backups")
    func grantFileIsExcludedFromBackup() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "api-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let store = NativePersonalAPIStore(url: url)
        let issued = try store.issue(name: "Shortcut", scope: .read, lifetime: .days(1), at: Date())
        #expect(try url.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
        try store.revoke(issued.grant.id, at: Date())
        var reread = url
        reread.removeCachedResourceValue(forKey: .isExcludedFromBackupKey)
        #expect(try reread.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
    }

    @Test("A grant file that cannot be read is not replaced")
    func unreadableFileStays() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "api-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let store = NativePersonalAPIStore(url: url)
        let damaged = Data("not a grant list".utf8)
        try damaged.write(to: url)
        #expect(throws: DecodingError.self) {
            try store.issue(name: "New", scope: .read, lifetime: .days(1), at: Date())
        }
        #expect(throws: DecodingError.self) { try store.revoke(UUID(), at: Date()) }
        #expect(try Data(contentsOf: url) == damaged)
        #expect(store.grants().isEmpty)
    }
}
