import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeAutomationRequestStoreUnreadableTests {
    private let url = FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString, isDirectory: true)
        .appendingPathComponent("requests.json")

    private func request() throws -> NativeAutomationEntryRequest {
        NativeAutomationEntryRequest(
            spaceID: UUID(), kind: .expense, amountText: "7.25", currency: "EUR",
            date: try FinancialDate(year: 2026, month: 11, day: 8), sourceUnitID: UUID(), destinationUnitID: nil,
            categoryID: UUID(), note: "Action")
    }

    /// The file cannot be read on a locked device. A new request must not replace the requests that wait in it.
    @Test func aFileThatCannotBeReadKeepsItsWaitingRequests() throws {
        let store = NativeAutomationRequestStore(url: url), waiting = try request()
        try store.add(waiting)
        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: url.path)
        #expect(throws: (any Error).self) { try store.add(try request()) }
        #expect(throws: (any Error).self) { try store.remove([try request()]) }
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
        #expect(store.pending() == [waiting])
    }
}
