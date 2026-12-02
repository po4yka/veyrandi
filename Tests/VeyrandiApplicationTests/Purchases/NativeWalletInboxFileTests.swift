import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativeWalletInboxFileTests {
    private let noon = Date(timeIntervalSince1970: 1_791_986_400)

    private func folder() -> URL {
        FileManager.default.temporaryDirectory.appending(path: "veyrandi-wallet-\(UUID().uuidString)")
    }

    private func entry(
        _ amount: String = "42.80", merchant: String = "Cafe Lumen", after seconds: TimeInterval = 0,
        spaceID: UUID? = nil
    ) -> NativeWalletInboxEntry {
        .init(
            amount: amount, currency: "EUR", merchant: merchant, card: "Synthetic card",
            capturedAt: noon.addingTimeInterval(seconds), timeZoneIdentifier: "Europe/Berlin", spaceID: spaceID)
    }

    @Test func missingFileReadsAsEmptyAndClearsWithoutError() throws {
        let inbox = NativeWalletInbox(url: folder().appending(path: "inbox.json"))
        #expect(try inbox.read().isEmpty)
        try inbox.clear()
        try inbox.keep([])
        #expect(!FileManager.default.fileExists(atPath: inbox.url.path))
    }

    @Test func appendCreatesTheFolderAndDropsARepeatedTrigger() throws {
        let root = folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let inbox = NativeWalletInbox(url: root.appending(path: "nested/inbox.json"))
        try inbox.append(entry())
        try inbox.append(entry(merchant: "CAFE LUMEN", after: 30))
        try inbox.append(entry(merchant: "Bakery Sol", after: 30))
        try inbox.append(entry(after: 61))
        let stored = try inbox.read()
        #expect(stored.map(\.merchant) == ["Cafe Lumen", "Bakery Sol", "Cafe Lumen"])
        #expect(stored.map(\.amount) == ["42.80", "42.80", "42.80"])
        #expect(stored.map(\.capturedAt) == [noon, noon.addingTimeInterval(30), noon.addingTimeInterval(61)])
    }

    @Test func identicalWalletPaymentsAreDeduplicatedWithinEachBook() throws {
        let root = folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let inbox = NativeWalletInbox(url: root.appending(path: "inbox.json"))
        let first = entry(spaceID: UUID())
        let second = entry(after: 20, spaceID: UUID())
        let unscoped = entry(after: 30)
        for payment in [first, second, unscoped, first, second, unscoped] { try inbox.append(payment) }
        #expect(try inbox.read() == [first, second, unscoped])
    }

    @Test func unreadableFileIsReplacedByTheNewEntry() throws {
        let root = folder()
        defer { try? FileManager.default.removeItem(at: root) }
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let inbox = NativeWalletInbox(url: root.appending(path: "inbox.json"))
        try Data("not json".utf8).write(to: inbox.url)
        #expect(throws: DecodingError.self) { try inbox.read() }
        try inbox.append(entry("7.10", merchant: "Kiosk"))
        let stored = try inbox.read()
        #expect(stored.map(\.merchant) == ["Kiosk"])
        #expect(stored.map(\.amount) == ["7.10"])
    }

    @Test func aFileThatCannotBeReadNowKeepsItsPayments() throws {
        let root = folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let inbox = NativeWalletInbox(url: root.appending(path: "inbox.json"))
        try inbox.append(entry())
        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: inbox.url.path)
        #expect(throws: (any Error).self) { try inbox.append(entry("7.10", merchant: "Kiosk")) }
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: inbox.url.path)
        #expect(try inbox.read().map(\.merchant) == ["Cafe Lumen"])
    }

    @Test func entryThatIsNotAPaymentIsStoredButNeverMerged() throws {
        let root = folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let inbox = NativeWalletInbox(url: root.appending(path: "inbox.json"))
        let declined = entry("0.00")
        try inbox.append(declined)
        try inbox.append(entry("0.00", after: 10))
        try inbox.append(entry())
        let stored = try inbox.read()
        #expect(stored.map(\.amount) == ["0.00", "0.00", "42.80"])
        var book = NativePurchaseBook()
        #expect(NativeWalletInbox.merge(stored, into: &book) == 1)
        #expect(book.captures.map(\.amount) == [try Money("42.80", currency: .eur)])
        #expect(throws: DomainValidationError.self) { try declined.capture() }
    }

    @Test func keepWritesOnlyTheGivenEntriesAndAnEmptyListRemovesTheFile() throws {
        let root = folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let inbox = NativeWalletInbox(url: root.appending(path: "inbox.json"))
        let otherBook = UUID()
        try inbox.append(entry(spaceID: otherBook))
        try inbox.append(entry(merchant: "Bakery Sol"))
        let openBook = UUID()
        let waiting = try inbox.read().filter { !NativeWalletInbox.belongs($0, to: openBook) }
        try inbox.keep(waiting)
        #expect(try inbox.read().map(\.merchant) == ["Cafe Lumen"])
        #expect(try inbox.read().map(\.spaceID) == [otherBook])
        try inbox.keep([])
        #expect(!FileManager.default.fileExists(atPath: inbox.url.path))
        #expect(try inbox.read().isEmpty)
    }

    @Test func clearRemovesTheStoredEntries() throws {
        let root = folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let inbox = NativeWalletInbox(url: root.appending(path: "inbox.json"))
        try inbox.append(entry())
        #expect(try inbox.read().count == 1)
        try inbox.clear()
        #expect(try inbox.read().isEmpty)
    }

    @Test(
        "A capture without a merchant, with a long card name, or at no real time is refused",
        arguments: [
            ("", "Synthetic card", 0.0), ("   ", "Synthetic card", 0.0),
            ("Cafe Lumen", String(repeating: "c", count: 121), 0.0), ("Cafe Lumen", "Synthetic card", Double.infinity),
        ])
    func invalidCapture(merchant: String, card: String, instant: Double) throws {
        let amount = try Money("12.00", currency: .eur)
        #expect(throws: DomainValidationError.invalidValue("wallet capture")) {
            try NativeWalletCapture(
                amount: amount, merchant: merchant, card: card,
                capturedAt: Date(timeIntervalSinceReferenceDate: instant), timeZoneIdentifier: "Europe/Berlin")
        }
    }

    @Test func captureTrimsItsTextAndKeepsAGivenIdentity() throws {
        let capture = try NativeWalletCapture(
            amount: Money("12.00", currency: .eur), merchant: "  Cafe Lumen ", card: " Synthetic card ",
            capturedAt: noon, timeZoneIdentifier: "Europe/Berlin", id: "synthetic-event")
        #expect(capture.merchant == "Cafe Lumen")
        #expect(capture.card == "Synthetic card")
        #expect(capture.id == "synthetic-event")
        #expect(capture.state == .pending)
    }
}
