import Foundation
import Testing
import VeyrandiApplication
import VeyrandiPersistence

@Suite("Diagnostics reports on this device")
struct NativeDiagnosticsStoreTests {
    private func store() throws -> (NativeDiagnosticsStore, URL) {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        return (NativeDiagnosticsStore(directory: directory), directory)
    }

    @Test("Diagnostics are off by default and keep no report")
    func offByDefault() throws {
        let (store, directory) = try store()
        defer { try? FileManager.default.removeItem(at: directory) }
        #expect(store.isEnabled == false)
        try store.receive(Data("{\"crash\":1}".utf8), at: Date())
        #expect(store.reports().isEmpty)
    }

    @Test("A report received while on is kept, newest first, and the oldest leave after the limit")
    func keepsNewestWithinLimit() throws {
        let (store, directory) = try store()
        defer { try? FileManager.default.removeItem(at: directory) }
        try store.setEnabled(true)
        for index in 0..<(NativeDiagnosticsStore.limit + 2) {
            try store.receive(Data("{\"n\":\(index)}".utf8), at: Date(timeIntervalSince1970: Double(index)))
        }
        let reports = store.reports()
        #expect(reports.count == NativeDiagnosticsStore.limit)
        #expect(reports.first?.receivedAt == Date(timeIntervalSince1970: Double(NativeDiagnosticsStore.limit + 1)))
        #expect(try String(contentsOf: #require(reports.first).url, encoding: .utf8).contains("\"n\""))
        #expect(NativeDiagnosticsStore(directory: directory).isEnabled)
    }

    @Test func previewsRequireAnEnabledStoreAndAReportInThatStore() async throws {
        let (disk, directory) = try store()
        defer { try? FileManager.default.removeItem(at: directory) }
        let reports: any NativeDiagnosticReports = disk
        try reports.setEnabled(true)
        try reports.receive(Data("{}".utf8), at: Date())
        let report = try #require(reports.reports().first)
        #expect(try await reports.contents(of: report) == "{}")
        let unrelated = NativeDiagnosticReport(
            url: directory.appending(path: "enabled"), receivedAt: report.receivedAt)
        await #expect(throws: CocoaError.self) { try await reports.contents(of: unrelated) }
        #expect(throws: CocoaError.self) {
            try reports.receive(Data("{}".utf8), at: Date(timeIntervalSince1970: .greatestFiniteMagnitude))
        }
        #expect(reports.reports() == [report])
        try reports.setEnabled(false)
        await #expect(throws: CocoaError.self) { try await reports.contents(of: report) }
    }

    @Test("Turning diagnostics off removes every kept report")
    func offRemovesReports() throws {
        let (store, directory) = try store()
        defer { try? FileManager.default.removeItem(at: directory) }
        try store.setEnabled(true)
        try store.receive(Data("{}".utf8), at: Date())
        try store.setEnabled(false)
        #expect(store.reports().isEmpty)
        #expect(store.isEnabled == false)
    }
}
