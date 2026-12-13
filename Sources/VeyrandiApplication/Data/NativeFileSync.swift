import CryptoKit
public import Foundation

public enum NativeFileSyncError: Error, Hashable, Sendable { case changedElsewhere, unreadable }

public struct NativeFileSyncState: Hashable, Sendable, Codable {
    public let digest: String
    public let uploadedAt: Date
}

public enum NativeFileSyncStatus: Hashable, Sendable { case upToDate, changedElsewhere, missing, neverUploaded }

public enum NativeFileSyncContent: Sendable { case missing, unreadable, data(Data) }

public protocol NativeFileSyncAccess: NativeFolderBookmarks {
    func readSync(in folder: URL) -> NativeFileSyncContent
    func replaceSync(_ sealed: Data, in folder: URL, after state: NativeFileSyncState?, replacing: Bool) throws
}

public struct NativeFileSync: Sendable {
    private let files: any NativeFileSyncAccess

    public init(files: any NativeFileSyncAccess) { self.files = files }

    public static let fileName = "Veyrandi.veyrandisync"

    @concurrent
    public func status(in folder: URL, after state: NativeFileSyncState?) async
        -> NativeFileSyncStatus
    {
        switch files.readSync(in: folder) {
        case .missing: return state == nil ? .neverUploaded : .missing
        case .unreadable: return .changedElsewhere
        case .data(let data):
            guard let state else { return .changedElsewhere }
            return Self.digest(data) == state.digest ? .upToDate : .changedElsewhere
        }
    }

    @concurrent
    public func upload(
        _ sealed: Data, to folder: URL, after state: NativeFileSyncState?,
        at instant: Date, replacing: Bool = false
    ) async throws -> NativeFileSyncState {
        try Task.checkCancellation()
        if !replacing, await status(in: folder, after: state) == .changedElsewhere {
            throw NativeFileSyncError.changedElsewhere
        }
        try Task.checkCancellation()
        try files.replaceSync(sealed, in: folder, after: state, replacing: replacing)
        guard case .data(let read) = files.readSync(in: folder), read == sealed else {
            throw NativeFileSyncError.unreadable
        }
        return .init(digest: Self.digest(read), uploadedAt: instant)
    }

    public static func requireCurrent(_ data: Data, after state: NativeFileSyncState) throws {
        guard digest(data) == state.digest else { throw NativeFileSyncError.changedElsewhere }
    }

    static func digest(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}
