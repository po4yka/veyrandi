public import Foundation
public import Observation
public import VeyrandiApplication

/// User-owned file sync as Settings shows it: the folder, the state of the file, and the one code that opens it.
@MainActor @Observable
public final class NativeFileSyncSession {
    public struct Services: Sendable {
        /// Encrypts every own book of this device under the code.
        let seal: @Sendable (NativeBackupRecoveryCode) async throws -> Data
        /// The code of file sync on this device, made at the first upload. It lives in the device-only Keychain.
        let code: @Sendable () async throws -> NativeBackupRecoveryCode
        public init(
            seal: @escaping @Sendable (NativeBackupRecoveryCode) async throws -> Data,
            code: @escaping @Sendable () async throws -> NativeBackupRecoveryCode
        ) {
            self.seal = seal; self.code = code
        }
    }

    public private(set) var folder: URL?
    public private(set) var status: NativeFileSyncStatus = .neverUploaded
    public private(set) var state: NativeFileSyncState?
    public private(set) var busy = false
    public private(set) var failed = false
    public private(set) var folderFailed = false
    private var folderVersion = 0
    private var writing = false
    private var loaded = false
    private let services: Services
    private let defaults: UserDefaults
    private static let folderKey = "native.fileSync.folder", stateKey = "native.fileSync.state"

    public init(services: Services, defaults: UserDefaults = .standard) {
        self.services = services; self.defaults = defaults
    }

    public var fileURL: URL? { folder?.appending(path: NativeFileSync.fileName) }

    public func load() async {
        guard !loaded else { await refresh(); return }
        let version = folderVersion
        let data = defaults.data(forKey: Self.folderKey)
        let resolved = await Self.resolve(data)
        guard !Task.isCancelled, folderVersion == version else { return }
        loaded = true
        folder = resolved
        state = defaults.data(forKey: Self.stateKey).flatMap {
            try? JSONDecoder().decode(NativeFileSyncState.self, from: $0)
        }
        await refresh()
    }

    public func choose(_ url: URL) async {
        guard !writing else { return }
        folderVersion += 1
        let version = folderVersion
        do {
            let bookmark = try await Self.bookmark(url)
            guard !Task.isCancelled, folderVersion == version, !writing else { return }
            loaded = true
            defaults.set(bookmark, forKey: Self.folderKey)
            defaults.removeObject(forKey: Self.stateKey)
            folder = url
            state = nil
            failed = false
            folderFailed = false
            await refresh()
        } catch {
            if !Task.isCancelled, folderVersion == version { folderFailed = true }
        }
    }

    /// Forgets the folder. The file stays in it.
    public func forget() {
        guard !writing else { return }
        folderVersion += 1
        loaded = true
        defaults.removeObject(forKey: Self.folderKey)
        defaults.removeObject(forKey: Self.stateKey)
        folder = nil
        state = nil
        status = .neverUploaded
        failed = false
        folderFailed = false
    }

    public func refresh() async {
        guard let folder else { status = .neverUploaded; return }
        let version = folderVersion
        let previous = state
        let result = await Self.readStatus(folder, previous: previous)
        if !Task.isCancelled, version == folderVersion, previous == state { status = result }
    }

    /// `replacing` is the explicit choice after another device changed the file.
    public func upload(replacing: Bool = false) async {
        if !loaded { await load() }
        guard let folder, !busy else { return }
        let version = folderVersion
        busy = true
        defer { busy = false }
        do {
            let sealed = try await services.seal(try await services.code())
            // The person changed or forgot the folder during the seal. Nothing goes to the old folder, and its
            // state does not become the state of the new one.
            guard folderVersion == version else { return }
            writing = true
            defer { writing = false }
            let next = try await Self.write(sealed, to: folder, previous: state, replacing: replacing)
            state = next
            defaults.set(try? JSONEncoder().encode(next), forKey: Self.stateKey)
            failed = false
        } catch NativeFileSyncError.changedElsewhere {
            failed = false
        } catch {
            failed = true
        }
        await refresh()
    }

    @concurrent
    private static func bookmark(_ url: URL) async throws -> Data {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        guard try url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory == true else {
            throw NativeFileSyncError.unreadable
        }
        return try url.bookmarkData()
    }

    @concurrent
    private static func resolve(_ bookmark: Data?) async -> URL? {
        guard let bookmark else { return nil }
        var stale = false
        return try? URL(resolvingBookmarkData: bookmark, bookmarkDataIsStale: &stale)
    }

    @concurrent
    private static func readStatus(_ folder: URL, previous: NativeFileSyncState?) async -> NativeFileSyncStatus {
        let access = folder.startAccessingSecurityScopedResource()
        defer { if access { folder.stopAccessingSecurityScopedResource() } }
        return NativeFileSync.status(in: folder, after: previous)
    }

    @concurrent
    private static func write(
        _ sealed: Data, to folder: URL, previous: NativeFileSyncState?, replacing: Bool
    ) async throws -> NativeFileSyncState {
        try Task.checkCancellation()
        let access = folder.startAccessingSecurityScopedResource()
        defer { if access { folder.stopAccessingSecurityScopedResource() } }
        return try NativeFileSync.upload(sealed, to: folder, after: previous, at: Date(), replacing: replacing)
    }

    /// Read only to show the code once, or to restore the file on this device.
    public func code() async -> NativeBackupRecoveryCode? { try? await services.code() }
}
