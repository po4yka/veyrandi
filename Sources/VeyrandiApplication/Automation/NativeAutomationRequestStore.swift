public import Foundation

public struct NativeAutomationRequestStore: Sendable {
    let url: URL

    public init(url: URL) { self.url = url }

    public func pending() -> [NativeAutomationEntryRequest] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([NativeAutomationEntryRequest].self, from: data)) ?? []
    }

    public func add(_ request: NativeAutomationEntryRequest) throws {
        try write(stored() + [request])
    }

    public func remove(_ done: [NativeAutomationEntryRequest]) throws {
        let saved = Set(done.map(\.id))
        try write(stored().filter { !saved.contains($0.id) })
    }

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
