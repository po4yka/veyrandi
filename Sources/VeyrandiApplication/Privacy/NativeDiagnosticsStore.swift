public import Foundation

/// System diagnostic reports (crashes and hangs) that the person chose to keep. They stay on the device; the person
/// reads a report and sends it with the share sheet. A report has call stacks and device facts, not book data.
public struct NativeDiagnosticsStore: Sendable {
    public struct Report: Hashable, Sendable, Identifiable {
        public let url: URL
        public let receivedAt: Date
        public var id: URL { url }
    }

    public static let limit = 20
    let directory: URL
    private var flag: URL { directory.appending(path: "enabled") }

    public init(directory: URL) { self.directory = directory }

    /// Off by default: no flag file means off.
    public var isEnabled: Bool { FileManager.default.fileExists(atPath: flag.path) }

    /// Off removes every kept report.
    public func setEnabled(_ enabled: Bool) throws {
        let files = FileManager.default
        if enabled {
            try files.createDirectory(at: directory, withIntermediateDirectories: true)
            try Data().write(to: flag, options: [.atomic, .completeFileProtection])
        } else if files.fileExists(atPath: directory.path) {
            try files.removeItem(at: directory)
        }
    }

    /// Keeps a report only while diagnostics are on, and only the newest `limit` reports.
    public func receive(_ payload: Data, at instant: Date) throws {
        guard isEnabled else { return }
        let name = "\(Int64((instant.timeIntervalSince1970 * 1000).rounded()))-\(UUID().uuidString).json"
        try payload.write(to: directory.appending(path: name), options: [.atomic, .completeFileProtection])
        for old in reports().dropFirst(Self.limit) { try FileManager.default.removeItem(at: old.url) }
    }

    /// The kept reports, newest first.
    public func reports() -> [Report] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? []
        return names.compactMap { name -> Report? in
            guard name.hasSuffix(".json"), let millis = name.split(separator: "-").first.flatMap({ Int64($0) })
            else { return nil }
            return Report(
                url: directory.appending(path: name), receivedAt: Date(timeIntervalSince1970: Double(millis) / 1000))
        }
        .sorted { $0.receivedAt > $1.receivedAt }
    }
}

extension NativeDiagnosticsStore {
    /// The folder of the app. Diagnostics belong to the device, not to a space.
    public static var standard: NativeDiagnosticsStore? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first.map {
            NativeDiagnosticsStore(directory: $0.appending(path: "Diagnostics", directoryHint: .isDirectory))
        }
    }
}
