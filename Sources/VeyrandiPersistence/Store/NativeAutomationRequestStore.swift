public import Foundation
public import VeyrandiApplication

public struct NativeAutomationRequestStore: NativeAutomationRequests {
    let url: URL

    public init(url: URL) { self.url = url }

    public func pending() -> [NativeAutomationEntryRequest] {
        do {
            return try stored(at: url)
        } catch {
            NativeFailureLog.record("automation request read", error)
            return []
        }
    }

    public func add(_ request: NativeAutomationEntryRequest) throws {
        try change { $0 + [request] }
    }

    public func remove(_ done: [NativeAutomationEntryRequest]) throws {
        let saved = Set(done.map(\.id))
        try change { $0.filter { !saved.contains($0.id) } }
    }

    private func stored(at url: URL) throws -> [NativeAutomationEntryRequest] {
        let data: Data
        do { data = try Data(contentsOf: url) } catch CocoaError.fileReadNoSuchFile { return [] }
        return try JSONDecoder().decode([NativeAutomationEntryRequest].self, from: data)
    }

    private func change(_ edit: ([NativeAutomationEntryRequest]) -> [NativeAutomationEntryRequest]) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        var coordinationError: NSError?
        var outcome: Result<Void, any Error>?
        NSFileCoordinator().coordinate(writingItemAt: url, options: .forMerging, error: &coordinationError) { file in
            outcome = Result { try write(edit(stored(at: file)), to: file) }
        }
        if let coordinationError { throw coordinationError }
        guard let outcome else { throw CocoaError(.fileWriteUnknown) }
        try outcome.get()
    }

    private func write(_ requests: [NativeAutomationEntryRequest], to url: URL) throws {
        let files = FileManager.default
        guard !requests.isEmpty else {
            if files.fileExists(atPath: url.path) { try files.removeItem(at: url) }
            return
        }
        try JSONEncoder().encode(requests).write(to: url, options: [.atomic, .completeFileProtection])
    }
}
