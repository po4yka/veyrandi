import Foundation
import Testing
import VeyrandiApplication
import VeyrandiPersistence

struct NativeMessageCaptureQueueFailureTests {
    private let directory = FileManager.default.temporaryDirectory.appending(path: "queue-\(UUID().uuidString)")
    private var store: NativeMessageCaptureStore { .init(directory: directory, now: Date.init) }

    private func request(_ text: String) -> NativeMessageCaptureRequest {
        .init(spaceID: nil, text: text, receivedAt: Date(timeIntervalSince1970: 1_790_208_000))
    }

    private func files() throws -> [URL] {
        try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
    }

    private func setReadable(_ readable: Bool, _ files: [URL]) throws {
        for file in files {
            try FileManager.default.setAttributes(
                [.posixPermissions: readable ? 0o600 : 0o000], ofItemAtPath: file.path)
        }
    }

    @Test func invalidClockDoesNotReplaceQueuedMessages() throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let first = request("Coffee 3.50")
        #expect(try store.add(first))
        let invalid = NativeMessageCaptureStore(directory: directory) {
            Date(timeIntervalSince1970: .greatestFiniteMagnitude)
        }
        #expect(throws: CocoaError.self) { try invalid.add(request("Paid 5 EUR")) }
        #expect(store.pending() == [first])
        #expect(try files().count == 1)
    }

    @Test func aMessageIsAddedWhileTheWaitingOnesCannotBeRead() throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let first = request("Coffee 3.50"), second = request("Paid 5 EUR")
        #expect(try store.add(first))
        let locked = try files()
        try setReadable(false, locked)
        #expect(store.pending().isEmpty)
        #expect(try store.add(second))
        #expect(store.pending() == [second])
        try setReadable(true, locked)
        #expect(store.pending() == [first, second])
    }

    @Test func messagesWaitInTheOrderTheyCameAndASavedOneLeavesItsFile() throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let requests = (1...12).map { request("Paid \($0) EUR") }
        for request in requests { #expect(try store.add(request)) }
        #expect(store.pending() == requests)
        try store.remove([requests[0], requests[5]])
        #expect(store.pending() == requests.filter { $0 != requests[0] && $0 != requests[5] })
        #expect(try files().count == 10)
    }

    @Test func aDamagedEntryFileIsRemovedAndDoesNotBlockTheOthers() throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let first = request("Coffee 3.50"), second = request("Paid 5 EUR")
        #expect(try store.add(first))
        try Data("not an entry".utf8).write(to: directory.appending(path: "0-damaged.json"))
        #expect(try store.add(second))
        #expect(store.pending() == [first, second])
        #expect(try store.claim(second.id, for: UUID()) != nil)
        #expect(try files().count == 2)
    }

    @Test func aQueueFolderThatCannotBeListedGivesNoMessages() throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        try Data("not a folder".utf8).write(to: directory)
        #expect(store.pending().isEmpty)
    }

    @Test func anEntryFileUsesTheUnlessOpenProtectionClassAlsoAfterAClaim() throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let probe = FileManager.default.temporaryDirectory.appending(path: "probe-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: probe) }
        try Data([1]).write(to: probe, options: .completeFileProtectionUnlessOpen)
        let keepsClasses = try probe.resourceValues(forKeys: [.fileProtectionKey]).fileProtection == .completeUnlessOpen
        #if os(iOS) && !targetEnvironment(simulator)
            #expect(keepsClasses)
        #endif
        guard keepsClasses else { return }
        let waiting = request("Coffee 3.50")
        #expect(try store.add(waiting))
        #expect(try files().first?.resourceValues(forKeys: [.fileProtectionKey]).fileProtection == .completeUnlessOpen)
        let space = UUID()
        #expect(try store.claim(waiting.id, for: space)?.spaceID == space)
        #expect(try files().count == 1)
        #expect(try files().first?.resourceValues(forKeys: [.fileProtectionKey]).fileProtection == .completeUnlessOpen)
    }
}
