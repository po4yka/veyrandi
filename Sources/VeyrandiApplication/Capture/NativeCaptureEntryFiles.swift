import Foundation

struct NativeCaptureEntryFiles<Entry: Codable & Sendable>: Sendable {
    let directory: URL
    let stage: String
    let now: @Sendable () -> Date

    func append(_ entry: Entry) throws {
        let microseconds = Int64(now().timeIntervalSince1970 * 1_000_000)
        try write(entry, to: directory.appending(path: "\(microseconds)-\(UUID().uuidString).json"))
    }

    func write(_ entry: Entry, to url: URL) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try JSONEncoder().encode(entry).write(to: url, options: [.atomic, .completeFileProtectionUnlessOpen])
    }

    func stored() throws -> [(url: URL, entry: Entry)] {
        let names: [String]
        do {
            names = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile {
            return []
        }
        var found: [(url: URL, entry: Entry)] = []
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
                found.append((url, try JSONDecoder().decode(Entry.self, from: data)))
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
