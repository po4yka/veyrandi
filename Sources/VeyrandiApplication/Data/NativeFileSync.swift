import CryptoKit
public import Foundation

public enum NativeFileSyncError: Error, Hashable, Sendable { case changedElsewhere, unreadable }

public struct NativeFileSyncState: Hashable, Sendable, Codable {
    public let digest: String
    public let uploadedAt: Date
}

public enum NativeFileSyncStatus: Hashable, Sendable { case upToDate, changedElsewhere, missing, neverUploaded }

public enum NativeFileSync {
    public static let fileName = "Veyrandi.veyrandisync"

    public static func status(in folder: URL, after state: NativeFileSyncState?) -> NativeFileSyncStatus {
        switch read(folder.appending(path: fileName)) {
        case .missing: return state == nil ? .neverUploaded : .missing
        case .unreadable: return .changedElsewhere
        case .data(let data):
            guard let state else { return .changedElsewhere }
            return digest(data) == state.digest ? .upToDate : .changedElsewhere
        }
    }

    public static func upload(
        _ sealed: Data, to folder: URL, after state: NativeFileSyncState?, at instant: Date, replacing: Bool = false
    ) throws -> NativeFileSyncState {
        let url = folder.appending(path: fileName)
        if !replacing, status(in: folder, after: state) == .changedElsewhere {
            throw NativeFileSyncError.changedElsewhere
        }
        var failure: NSError?
        var written: (any Error)?
        NSFileCoordinator().coordinate(writingItemAt: url, options: .forReplacing, error: &failure) { url in
            do {
                if !replacing, FileManager.default.fileExists(atPath: url.path) {
                    guard let state else { throw NativeFileSyncError.changedElsewhere }
                    let current: Data
                    do {
                        current = try Data(contentsOf: url)
                    } catch {
                        throw NativeFileSyncError.unreadable
                    }
                    guard digest(current) == state.digest else { throw NativeFileSyncError.changedElsewhere }
                }
                try sealed.write(to: url, options: .atomic)
            } catch { written = error }
        }
        if let error = failure ?? written { throw error }
        guard case .data(let read) = read(url), read == sealed else { throw NativeFileSyncError.unreadable }
        return .init(digest: digest(read), uploadedAt: instant)
    }

    private enum Read { case missing, unreadable, data(Data) }

    private static func read(_ url: URL) -> Read {
        var result = Read.unreadable
        var failure: NSError?
        NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &failure) { url in
            do {
                result = .data(try Data(contentsOf: url))
            } catch {
                if !FileManager.default.fileExists(atPath: url.path) {
                    result = .missing
                } else {
                    NativeFailureLog.record("Sync file reading", error)
                }
            }
        }
        if let failure, failure.domain == NSCocoaErrorDomain, failure.code == NSFileReadNoSuchFileError {
            return .missing
        }
        return result
    }

    static func digest(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}
