public import Foundation
public import VeyrandiApplication

public struct NativeDiagnosticsStore: NativeDiagnosticReports {
    public static let limit = 20
    let directory: URL
    private var flag: URL { directory.appending(path: "enabled") }

    public init(directory: URL) { self.directory = directory }

    public var isEnabled: Bool { FileManager.default.fileExists(atPath: flag.path) }

    public func setEnabled(_ enabled: Bool) throws {
        let files = FileManager.default
        if enabled {
            try files.createDirectory(at: directory, withIntermediateDirectories: true)
            try Data().write(to: flag, options: [.atomic, .completeFileProtection])
        } else if files.fileExists(atPath: directory.path) {
            try files.removeItem(at: directory)
        }
    }

    public func receive(_ payload: Data, at instant: Date) throws {
        guard isEnabled else { return }
        guard let millis = Int64(exactly: (instant.timeIntervalSince1970 * 1000).rounded()) else {
            throw CocoaError(.fileWriteUnknown)
        }
        let name = "\(millis)-\(UUID().uuidString).json"
        try payload.write(to: directory.appending(path: name), options: [.atomic, .completeFileProtection])
        for old in reports().dropFirst(Self.limit) { try FileManager.default.removeItem(at: old.url) }
    }

    @concurrent public func contents(of report: NativeDiagnosticReport) async throws -> String {
        guard isEnabled, reports().contains(report) else { throw CocoaError(.fileReadNoPermission) }
        return try String(contentsOf: report.url, encoding: .utf8)
    }

    public func reports() -> [NativeDiagnosticReport] {
        let names: [String]
        do {
            names = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        } catch CocoaError.fileReadNoSuchFile, CocoaError.fileNoSuchFile {
            names = []
        } catch {
            NativeFailureLog.record("Diagnostics listing", error)
            names = []
        }
        return names.compactMap { name -> NativeDiagnosticReport? in
            guard name.hasSuffix(".json"), let millis = name.split(separator: "-").first.flatMap({ Int64($0) })
            else { return nil }
            return NativeDiagnosticReport(
                url: directory.appending(path: name), receivedAt: Date(timeIntervalSince1970: Double(millis) / 1000))
        }
        .sorted { $0.receivedAt > $1.receivedAt }
    }
}

extension NativeDiagnosticsStore {
    public static var standard: NativeDiagnosticsStore? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first.map {
            NativeDiagnosticsStore(directory: $0.appending(path: "Diagnostics", directoryHint: .isDirectory))
        }
    }
}
