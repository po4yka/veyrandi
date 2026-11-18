import CryptoKit
public import Foundation

public enum NativeFileSyncError: Error, Hashable, Sendable { case changedElsewhere, unreadable }

/// What this device last wrote: the digest of the file and when.
public struct NativeFileSyncState: Hashable, Sendable, Codable {
    public let digest: String
    public let uploadedAt: Date
}

public enum NativeFileSyncStatus: Hashable, Sendable { case upToDate, changedElsewhere, missing, neverUploaded }

/// User-owned file sync (F-115): one encrypted backup file in a folder that the person picks in Files. The
/// provider of the folder stores and moves the file; it gets only ciphertext. A file that another device changed
/// is never overwritten without an explicit Replace, and no retry deletes the file.
public enum NativeFileSync {
    public static let fileName = "Veyrandi.veyrandisync"

    /// A file that exists but cannot be read counts as changed elsewhere, so no upload replaces it unasked.
    public static func status(in folder: URL, after state: NativeFileSyncState?) -> NativeFileSyncStatus {
        switch read(folder.appending(path: fileName)) {
        case .missing: return state == nil ? .neverUploaded : .missing
        case .unreadable: return .changedElsewhere
        case .data(let data):
            guard let state else { return .changedElsewhere }
            return digest(data) == state.digest ? .upToDate : .changedElsewhere
        }
    }

    /// Writes the file, reads it back, and returns the new state. `replacing` is the person's choice after a conflict.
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
                // The check repeats inside the coordinated write, so a file that came after the first check stays.
                if !replacing, FileManager.default.fileExists(atPath: url.path) {
                    guard let state, let current = try? Data(contentsOf: url), digest(current) == state.digest else {
                        throw NativeFileSyncError.changedElsewhere
                    }
                }
                try sealed.write(to: url, options: .atomic)
            } catch { written = error }
        }
        if let error = failure ?? written { throw error }
        guard case .data(let read) = read(url), read == sealed else { throw NativeFileSyncError.unreadable }
        return .init(digest: digest(read), uploadedAt: instant)
    }

    private enum Read { case missing, unreadable, data(Data) }

    /// A coordinated read, so a file provider downloads a file that is not on this device yet.
    private static func read(_ url: URL) -> Read {
        var result = Read.unreadable
        var failure: NSError?
        NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &failure) { url in
            if let data = try? Data(contentsOf: url) {
                result = .data(data)
            } else if !FileManager.default.fileExists(atPath: url.path) {
                result = .missing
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
