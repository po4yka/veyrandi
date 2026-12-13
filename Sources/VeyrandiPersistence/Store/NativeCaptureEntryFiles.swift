public import Foundation
public import VeyrandiApplication

private struct NativeCaptureEntryFiles<Entry: Codable & Sendable>: NativeCaptureEntries {
    let directory: URL
    let stage: String
    let now: @Sendable () -> Date

    func append(_ entry: Entry) throws {
        guard let microseconds = Int64(exactly: (now().timeIntervalSince1970 * 1_000_000).rounded(.towardZero)) else {
            throw CocoaError(.fileWriteUnknown)
        }
        try write(entry, to: "\(microseconds)-\(UUID().uuidString).json")
    }

    func remove(_ id: String) throws {
        try FileManager.default.removeItem(at: directory.appending(component: id))
    }

    func write(_ entry: Entry, to id: String) throws {
        let url = directory.appending(component: id)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try JSONEncoder().encode(entry).write(to: url, options: [.atomic, .completeFileProtectionUnlessOpen])
    }

    func stored() throws -> [(id: String, entry: Entry)] {
        let names: [String]
        do {
            names = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile {
            return []
        }
        var found: [(id: String, entry: Entry)] = []
        for name in names.sorted() where name.hasSuffix(".json") {
            let url = directory.appending(path: name)
            let data: Data
            do {
                data = try Data(contentsOf: url)
            } catch {
                NativeFailureLog.record(stage, error)
                continue
            }
            do {
                found.append((name, try JSONDecoder().decode(Entry.self, from: data)))
            } catch {
                NativeFailureLog.record(stage, error)
                do {
                    try FileManager.default.removeItem(at: url)
                } catch {
                    NativeFailureLog.record(stage, error)
                }
            }
        }
        return found
    }
}

extension NativeMessageCaptureStore {
    public init(directory: URL, now: @escaping @Sendable () -> Date) {
        self.init(files: NativeCaptureEntryFiles(directory: directory, stage: "message capture queue read", now: now))
    }

    public static func shared(now: @escaping @Sendable () -> Date) -> NativeMessageCaptureStore? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.dev.po4yka.veyrandi").map {
            NativeMessageCaptureStore(directory: $0.appending(path: "Capture").appending(path: "Messages"), now: now)
        }
    }
}

extension NativeWalletInbox {
    public init(directory: URL, now: @escaping @Sendable () -> Date) {
        self.init(files: NativeCaptureEntryFiles(directory: directory, stage: "wallet inbox read", now: now))
    }
}
