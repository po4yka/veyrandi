import Foundation
import Testing
import VeyrandiApplication

struct NativeMessageCaptureQueueFailureTests {
    private func corruptQueue() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: "queue-\(UUID().uuidString).json")
        try Data("not a queue".utf8).write(to: url)
        return url
    }

    @Test func anUnreadableQueueListsNothingPending() throws {
        let url = try corruptQueue()
        defer { try? FileManager.default.removeItem(at: url) }
        #expect(NativeMessageCaptureStore(url: url).pending().isEmpty)
    }

    @Test func anUnreadableQueueRefusesANewRequestAndStaysUntouched() throws {
        let url = try corruptQueue()
        defer { try? FileManager.default.removeItem(at: url) }
        let request = NativeMessageCaptureRequest(
            spaceID: nil, text: "Coffee 3.50", receivedAt: Date(timeIntervalSince1970: 1_790_208_000))
        #expect(throws: DecodingError.self) { try NativeMessageCaptureStore(url: url).add(request) }
        #expect(try Data(contentsOf: url) == Data("not a queue".utf8))
    }
}
