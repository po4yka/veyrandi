import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeAutomationRequestStoreTests {
    private let url = FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString, isDirectory: true)
        .appendingPathComponent("requests.json")
    private let space = UUID(), unit = UUID(), category = UUID()

    private func request(_ amount: String = "7.25") throws -> NativeAutomationEntryRequest {
        NativeAutomationEntryRequest(
            spaceID: space, kind: .expense, amountText: amount, currency: "EUR",
            date: try FinancialDate(year: 2026, month: 11, day: 8), sourceUnitID: unit, destinationUnitID: nil,
            categoryID: category, note: "Action")
    }

    @Test func aRequestSurvivesARelaunchUntilItsDraftIsSaved() throws {
        let first = NativeAutomationRequestStore(url: url), sent = try request()
        try first.add(sent)
        let again = NativeAutomationRequestStore(url: url)
        #expect(again.pending() == [sent])
        try again.remove([sent])
        #expect(NativeAutomationRequestStore(url: url).pending().isEmpty)
    }

    @Test func twoEqualRequestsStayTwoRequests() throws {
        let store = NativeAutomationRequestStore(url: url)
        let one = try request(), two = try request()
        #expect(one != two, "Each request has its own identity")
        try store.add(one)
        try store.add(two)
        #expect(store.pending().count == 2, "The person sent the action twice")
        try store.remove([one])
        #expect(store.pending() == [two])
    }

    @Test func concurrentUpdatesPreserveBothTheRemovalAndEachNewRequest() async throws {
        let original = try request()
        let requests = try (1...8).map { try request(String($0)) }
        let file = url
        let store = NativeAutomationRequestStore(url: file)
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
        try store.add(original)
        try await withThrowingTaskGroup(of: Void.self) { group in
            group.addTask { try NativeAutomationRequestStore(url: file).remove([original]) }
            for one in requests {
                group.addTask { try NativeAutomationRequestStore(url: file).add(one) }
            }
            try await group.waitForAll()
        }
        #expect(Set(store.pending().map(\.id)) == Set(requests.map(\.id)))
        #expect(store.pending().count == requests.count)
    }

    @Test func anUnreadableFileGivesNoRequest() throws {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: url)
        #expect(NativeAutomationRequestStore(url: url).pending().isEmpty)
    }
}
