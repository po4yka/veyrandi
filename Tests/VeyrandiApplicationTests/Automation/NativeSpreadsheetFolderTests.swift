import Foundation
import Testing
import VeyrandiApplication
import VeyrandiPersistence

struct NativeSpreadsheetFolderTests {
    @Test func anEmptyBookmarkMeansNoFolder() async {
        #expect(await NativeSpreadsheetFolder.resolve(Data(), using: NativeSelectedFiles()) == .none)
    }

    @Test func aBrokenBookmarkMeansTheFolderIsUnavailable() async {
        #expect(
            await NativeSpreadsheetFolder.resolve(Data("not a bookmark".utf8), using: NativeSelectedFiles())
                == .unavailable)
    }

    @Test func aValidBookmarkResolvesToTheFolder() async throws {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("spreadsheet-folder-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let bookmark = try folder.bookmarkData()
        guard case .available(let url) = await NativeSpreadsheetFolder.resolve(bookmark, using: NativeSelectedFiles())
        else {
            Issue.record("The bookmark did not resolve")
            return
        }
        #expect(url.resolvingSymlinksInPath().path == folder.resolvingSymlinksInPath().path)
    }
}
