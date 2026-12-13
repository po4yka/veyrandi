import Foundation
import Testing
import VeyrandiCore
import VeyrandiPersistence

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

    private func files(_ root: URL) throws -> [URL] {
        try FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)
    }

    private func setReadable(_ readable: Bool, _ files: [URL]) throws {
        for file in files {
            try FileManager.default.setAttributes(
                [.posixPermissions: readable ? 0o600 : 0o000], ofItemAtPath: file.path)
        }
    }

    @Test func aMissingFolderReadsAsEmptyAndRemovesWithoutError() throws {
        let root = folder()
        let inbox = NativeWalletInbox(directory: root, now: Date.init)
        #expect(try inbox.read().isEmpty)
        try inbox.remove([entry()])
        #expect(!FileManager.default.fileExists(atPath: root.path))
    }

    @Test func appendCreatesTheFolderAndARepeatedTriggerReadsAsOnePayment() throws {
        let root = folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let inbox = NativeWalletInbox(directory: root.appending(path: "nested/inbox"), now: Date.init)
        try inbox.append(entry())
        try inbox.append(entry(merchant: "CAFE LUMEN", after: 30))
        try inbox.append(entry(merchant: "Bakery Sol", after: 30))
        try inbox.append(entry(after: 61))
        let stored = try inbox.read()
        #expect(stored.map(\.merchant) == ["Cafe Lumen", "Bakery Sol", "Cafe Lumen"])
        #expect(stored.map(\.amount) == ["42.80", "42.80", "42.80"])
        #expect(stored.map(\.capturedAt) == [noon, noon.addingTimeInterval(30), noon.addingTimeInterval(61)])
        #expect(try files(root.appending(path: "nested/inbox")).count == 4)
    }

    @Test func identicalWalletPaymentsAreDeduplicatedWithinEachBook() throws {
        let root = folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let inbox = NativeWalletInbox(directory: root, now: Date.init)
        let first = entry(spaceID: UUID())
        let second = entry(after: 20, spaceID: UUID())
        let unscoped = entry(after: 30)
        for payment in [first, second, unscoped, first, second, unscoped] { try inbox.append(payment) }
        #expect(try inbox.read() == [first, second, unscoped])
    }

    @Test func entriesReadInTheOrderTheyCame() throws {
        let root = folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let inbox = NativeWalletInbox(directory: root, now: Date.init)
        let payments = (1...12).map { entry("\($0).00", after: TimeInterval(-$0)) }
        for payment in payments { try inbox.append(payment) }
        #expect(try inbox.read() == payments)
    }

    @Test func aDamagedEntryFileIsRemovedAndDoesNotBlockTheOthers() throws {
        let root = folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let inbox = NativeWalletInbox(directory: root, now: Date.init)
        try inbox.append(entry())
        try Data("not json".utf8).write(to: root.appending(path: "0-damaged.json"))
        try inbox.append(entry("7.10", merchant: "Kiosk"))
        #expect(try inbox.read().map(\.merchant) == ["Cafe Lumen", "Kiosk"])
        #expect(try files(root).count == 2)
    }

    @Test func aDamagedEntryFileThatCannotBeRemovedDoesNotBlockTheOthers() throws {
        let root = folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let inbox = NativeWalletInbox(directory: root, now: Date.init)
        try inbox.append(entry())
        try Data("not json".utf8).write(to: root.appending(path: "0-damaged.json"))
        try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: root.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: root.path) }
        #expect(try inbox.read() == [entry()])
        #expect(try files(root).count == 2)
    }

    @Test func aPaymentIsAppendedWhileTheStoredOnesCannotBeRead() throws {
        let root = folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let inbox = NativeWalletInbox(directory: root, now: Date.init)
        try inbox.append(entry())
        let locked = try files(root)
        try setReadable(false, locked)
        try inbox.append(entry("7.10", merchant: "Kiosk"))
        try inbox.append(entry(after: 30))
        #expect(try inbox.read().map(\.merchant) == ["Kiosk", "Cafe Lumen"])
        try inbox.remove([entry("7.10", merchant: "Kiosk")])
        try setReadable(true, locked)
        #expect(try inbox.read() == [entry()])
        #expect(try files(root).count == 2)
    }

    @Test func entryThatIsNotAPaymentIsStoredButNeverMerged() throws {
        let root = folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let inbox = NativeWalletInbox(directory: root, now: Date.init)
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

    @Test func removeTakesTheGivenEntriesWithTheirRepeatsAndLeavesTheOthers() throws {
        let root = folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let inbox = NativeWalletInbox(directory: root, now: Date.init)
        let otherBook = UUID()
        try inbox.append(entry(spaceID: otherBook))
        try inbox.append(entry(merchant: "Bakery Sol"))
        try inbox.append(entry(merchant: "Bakery Sol", after: 20))
        let openBook = UUID()
        let mine = try inbox.read().filter { NativeWalletInbox.belongs($0, to: openBook) }
        #expect(mine.map(\.merchant) == ["Bakery Sol"])
        try inbox.remove(mine)
        #expect(try inbox.read().map(\.spaceID) == [otherBook])
        #expect(try files(root).count == 1)
        try inbox.remove(try inbox.read())
        #expect(try inbox.read().isEmpty)
        #expect(try files(root).isEmpty)
    }

    @Test func anEntryFileUsesTheUnlessOpenProtectionClass() throws {
        let root = folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let probe = root.appending(path: "probe")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try Data([1]).write(to: probe, options: .completeFileProtectionUnlessOpen)
        let keepsClasses = try probe.resourceValues(forKeys: [.fileProtectionKey]).fileProtection == .completeUnlessOpen
        #if os(iOS) && !targetEnvironment(simulator)
            #expect(keepsClasses)
        #endif
        guard keepsClasses else { return }
        let inbox = NativeWalletInbox(directory: root.appending(path: "inbox"), now: Date.init)
        try inbox.append(entry())
        let file = try #require(try files(root.appending(path: "inbox")).first)
        #expect(try file.resourceValues(forKeys: [.fileProtectionKey]).fileProtection == .completeUnlessOpen)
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
