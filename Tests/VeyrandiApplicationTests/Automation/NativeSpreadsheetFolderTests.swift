import Foundation
import Testing
import VeyrandiApplication

struct NativeSpreadsheetFolderTests {
    @Test func anEmptyBookmarkMeansNoFolder() {
        #expect(NativeSpreadsheetFolder.resolve(Data()) == .none)
    }

    @Test func aBrokenBookmarkMeansTheFolderIsUnavailable() {
        #expect(NativeSpreadsheetFolder.resolve(Data("not a bookmark".utf8)) == .unavailable)
    }

    @Test func aValidBookmarkResolvesToTheFolder() throws {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("spreadsheet-folder-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let bookmark = try folder.bookmarkData()
        guard case .available(let url) = NativeSpreadsheetFolder.resolve(bookmark) else {
            Issue.record("The bookmark did not resolve")
            return
        }
        #expect(url.resolvingSymlinksInPath().path == folder.resolvingSymlinksInPath().path)
    }
}
