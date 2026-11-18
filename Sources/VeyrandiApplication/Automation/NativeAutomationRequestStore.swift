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
        try write(stored() + [request])
    }

    /// Removes the requests whose drafts are saved.
    public func remove(_ done: [NativeAutomationEntryRequest]) throws {
        let saved = Set(done.map(\.id))
        try write(stored().filter { !saved.contains($0.id) })
    }

    /// The requests for a change. A file that exists and cannot be read now, such as on a locked device, stops the
    /// change: a write would replace the waiting requests with the new list.
    private func stored() throws -> [NativeAutomationEntryRequest] {
        guard FileManager.default.fileExists(atPath: url.path) else { return [] }
        let data = try Data(contentsOf: url)
        return (try? JSONDecoder().decode([NativeAutomationEntryRequest].self, from: data)) ?? []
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
