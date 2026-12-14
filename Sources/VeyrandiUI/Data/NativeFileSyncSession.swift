public import Foundation
public import Observation
public import VeyrandiApplication

@MainActor @Observable
public final class NativeFileSyncSession {
    public struct Services: Sendable {
        let seal: @Sendable (NativeBackupRecoveryCode) async throws -> Data
        let code: @Sendable () async throws -> NativeBackupRecoveryCode
        let files: any NativeFileSyncAccess
        var sync: NativeFileSync { .init(files: files) }
        let stage: @Sendable (URL) async throws -> NativeRestoreFile
        public init(
            files: any NativeFileSyncAccess, stage: @escaping @Sendable (URL) async throws -> NativeRestoreFile,
            seal: @escaping @Sendable (NativeBackupRecoveryCode) async throws -> Data,
            code: @escaping @Sendable () async throws -> NativeBackupRecoveryCode
        ) {
            self.files = files
            self.stage = stage
            self.seal = seal; self.code = code
        }
    }

    public private(set) var folder: URL?
    public private(set) var status: NativeFileSyncStatus = .neverUploaded
    public private(set) var state: NativeFileSyncState?
    public var busy: Bool { selecting || uploading }
    private var selecting = false
    private var uploading = false
    public private(set) var failed = false
    public private(set) var folderFailed = false
    private var folderVersion = 0
    private var writing = false
    private var loaded = false
    private let services: Services
    private let preferences: any NativeDevicePreferenceStore
    private let now: @Sendable () -> Date
    private static let folderKey = "native.fileSync.folder", stateKey = "native.fileSync.state"

    public init(
        services: Services, preferences: any NativeDevicePreferenceStore, now: @escaping @Sendable () -> Date
    ) {
        self.services = services; self.preferences = preferences; self.now = now
    }

    public var fileURL: URL? { folder?.appending(path: NativeFileSync.fileName) }

    public func load() async {
        guard !selecting else { return }
        guard !loaded else { await refresh(); return }
        let version = folderVersion
        let data = preferences.value(Data.self, forKey: Self.folderKey)
        var resolved: URL?
        var unresolved = false
        do {
            if let data { resolved = try await services.files.resolve(data) }
        } catch {
            unresolved = true
        }
        guard !loaded, !Task.isCancelled, folderVersion == version else { return }
        loaded = true
        folder = resolved
        if unresolved { folderFailed = true }
        state = preferences.value(NativeFileSyncState.self, forKey: Self.stateKey)
        await refresh()
    }

    public func choose(_ url: URL) async {
        guard !writing else { return }
        folderVersion += 1
        let version = folderVersion
        selecting = true
        defer { if folderVersion == version { selecting = false } }
        do {
            let bookmark = try await services.files.bookmark(url)
            guard !Task.isCancelled, folderVersion == version, !writing else { return }
            loaded = true
            preferences.set(bookmark, forKey: Self.folderKey)
            preferences.set(NativeFileSyncState?.none, forKey: Self.stateKey)
            folder = url
            state = nil
            status = .neverUploaded
            selecting = false
            failed = false
            folderFailed = false
            await refresh()
        } catch {
            if !Task.isCancelled, folderVersion == version { folderFailed = true }
        }
    }

    public func forget() {
        guard !writing else { return }
        folderVersion += 1
        selecting = false
        loaded = true
        preferences.set(Data?.none, forKey: Self.folderKey)
        preferences.set(NativeFileSyncState?.none, forKey: Self.stateKey)
        folder = nil
        state = nil
        status = .neverUploaded
        failed = false
        folderFailed = false
    }

    public func refresh() async {
        guard !selecting else { return }
        guard let folder else { status = .neverUploaded; return }
        let version = folderVersion
        let previous = state
        let result = await services.sync.status(in: folder, after: previous)
        if !Task.isCancelled, version == folderVersion, previous == state { status = result }
    }

    public func upload(replacing: Bool = false) async {
        guard !busy else { return }
        let version = folderVersion
        uploading = true
        defer { uploading = false }
        if !loaded { await load() }
        guard let folder, version == folderVersion, !Task.isCancelled,
            !replacing || status == .changedElsewhere
        else { return }
        do {
            let sealed = try await services.seal(try await services.code())
            guard folderVersion == version else { return }
            writing = true
            defer { writing = false }
            let next = try await services.sync.upload(
                sealed, to: folder, after: state, at: now(), replacing: replacing)
            state = next
            preferences.set(next, forKey: Self.stateKey)
            failed = false
        } catch {
            guard version == folderVersion, !Task.isCancelled else { return }
            failed = error as? NativeFileSyncError != .changedElsewhere
        }
        await refresh()
    }

    public func restoreFile() async throws -> (file: NativeRestoreFile, code: NativeBackupRecoveryCode) {
        guard !selecting else { throw NativeFileSyncError.changedElsewhere }
        guard let folder else { throw NativeFileSyncError.unreadable }
        let version = folderVersion
        let code = try await services.code()
        guard folderVersion == version else { throw NativeFileSyncError.changedElsewhere }
        let copy = try await services.stage(folder)
        guard folderVersion == version, self.folder == folder else { throw NativeFileSyncError.changedElsewhere }
        try Task.checkCancellation()
        return (copy, code)
    }

    public func code() async -> NativeBackupRecoveryCode? {
        do {
            return try await services.code()
        } catch {
            failed = true
            return nil
        }
    }
}
