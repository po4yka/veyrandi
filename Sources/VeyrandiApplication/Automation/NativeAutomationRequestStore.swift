public import Foundation

/// The Record requests that wait for their book. The file has complete protection, so it cannot be read while the
/// device is locked. A request stays until the host saves its draft, so the end of the app does not lose it.
public struct NativeAutomationRequestStore: Sendable {
    let url: URL

    public init(url: URL) { self.url = url }

    /// The waiting requests. An unreadable file gives none, because a request that cannot be read cannot be reviewed.
    public func pending() -> [NativeAutomationEntryRequest] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([NativeAutomationEntryRequest].self, from: data)) ?? []
    }

    public func add(_ request: NativeAutomationEntryRequest) throws {
        try write(pending() + [request])
    }

    /// Removes the requests whose drafts are saved.
    public func remove(_ done: [NativeAutomationEntryRequest]) throws {
        let saved = Set(done.map(\.id))
        try write(pending().filter { !saved.contains($0.id) })
    }

    private func write(_ requests: [NativeAutomationEntryRequest]) throws {
        let files = FileManager.default
        guard !requests.isEmpty else {
            if files.fileExists(atPath: url.path) { try files.removeItem(at: url) }
            return
        }
        try files.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(requests).write(to: url, options: [.atomic, .completeFileProtection])
    }
}
