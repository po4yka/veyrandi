import Foundation
import Testing
import VeyrandiApplication
@testable import VeyrandiPersistence

struct NativeDiagnosticsStoreListingTests {
    @Test func aDirectoryThatIsAFileListsNoReports() throws {
        let file = FileManager.default.temporaryDirectory.appending(path: "diagnostics-\(UUID().uuidString)")
        try Data("x".utf8).write(to: file)
        defer { try? FileManager.default.removeItem(at: file) }
        #expect(NativeDiagnosticsStore(directory: file).reports().isEmpty)
    }

    @Test func aReportIsIdentifiedByItsFileAndTheStandardStoreLivesInDiagnostics() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: "diagnostics-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = NativeDiagnosticsStore(directory: directory)
        try store.setEnabled(true)
        try store.receive(Data("{}".utf8), at: Date(timeIntervalSince1970: 1_790_208_000))
        let report = try #require(store.reports().first)
        #expect(report.id == report.url)
        #expect(try #require(NativeDiagnosticsStore.standard).directory.lastPathComponent == "Diagnostics")
    }
}
