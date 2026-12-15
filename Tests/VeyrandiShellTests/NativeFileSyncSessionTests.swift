import Foundation
import Testing
import VeyrandiApplication
import VeyrandiPersistence
@testable import VeyrandiUI

@MainActor
@Suite("File sync session")
struct NativeFileSyncSessionTests {
    private struct SealFailure: Error {}

    private final class Scratch {
        let folder: URL
        let suite: String
        let defaults: UserDefaults
        let preferences: UserDefaultsPreferenceStore
        init() throws {
            folder = FileManager.default.temporaryDirectory.appending(path: "filesync-session-\(UUID().uuidString)")
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            suite = "filesync-session-\(UUID().uuidString)"
            defaults = try #require(UserDefaults(suiteName: suite))
            preferences = UserDefaultsPreferenceStore(suiteName: suite)
        }
        var file: URL { folder.appending(path: NativeFileSync.fileName) }
        deinit {
            try? FileManager.default.removeItem(at: folder)
            defaults.removePersistentDomain(forName: suite)
        }
    }

    private static let code = try? NativeBackupRecoveryCode(keyMaterial: Data(repeating: 3, count: 32))

    private func services(
        sealed: Data = Data("sealed".utf8), failSeal: Bool = false, failCode: Bool = false, keptBefore: Date? = nil
    ) throws -> NativeFileSyncSession.Services {
        let code = try NativeBackupRecoveryCode(keyMaterial: Data(repeating: 3, count: 32))
        return .init(
            files: NativeSelectedFiles(), stage: NativeRestoreStaging.copy,
            seal: { _ in
                if failSeal { throw SealFailure() }
                return sealed
            },
            code: {
                if failCode { throw SealFailure() }
                return code
            },
            keptBefore: { keptBefore })
    }

    @MainActor private final class SessionBox { var session: NativeFileSyncSession? }

    @Test func restoreCopiesRetainTheirOwnBytesAndReleaseOnlyTheirDirectory() async throws {
        let scratch = try Scratch()
        let source = scratch.folder.appending(path: NativeFileSync.fileName)
        try Data([1]).write(to: source)
        var first: NativeRestoreFile? = try await NativeRestoreStaging.copy(from: scratch.folder)
        let firstURL = try #require(first?.url)
        try Data([2]).write(to: source)
        let second = try await NativeRestoreStaging.copy(from: scratch.folder)
        #expect(try Data(contentsOf: firstURL) == Data([1]))
        first = nil
        #expect(!FileManager.default.fileExists(atPath: firstURL.path))
        #expect(try Data(contentsOf: second.url) == Data([2]))
        #expect(try Data(contentsOf: source) == Data([2]))
    }

    @Test("A folder that is forgotten during the seal gets no file and leaves no state")
    func forgetDuringSeal() async throws {
        let scratch = try Scratch()
        let box = SessionBox()
        let code = try NativeBackupRecoveryCode(keyMaterial: Data(repeating: 3, count: 32))
        let session = NativeFileSyncSession(
            services: .init(
                files: NativeSelectedFiles(), stage: NativeRestoreStaging.copy,
                seal: { _ in
                    await MainActor.run { box.session?.forget() }
                    return Data("sealed".utf8)
                },
                code: { code }),
            preferences: scratch.preferences, now: Date.init)
        box.session = session
        await session.choose(scratch.folder)
        await session.upload()
        #expect(session.folder == nil)
        #expect(session.state == nil)
        #expect(!FileManager.default.fileExists(atPath: scratch.file.path))
        #expect(!session.failed)
        #expect(!session.busy)
    }

    @Test("Without a folder nothing is uploaded and the status is never uploaded")
    func noFolder() async throws {
        let scratch = try Scratch()
        let session = NativeFileSyncSession(services: try services(), preferences: scratch.preferences, now: Date.init)
        #expect(session.folder == nil)
        #expect(session.fileURL == nil)
        #expect(session.status == .neverUploaded)
        await session.upload()
        #expect(session.state == nil)
        #expect(!session.failed)
        #expect(!session.busy)
    }

    @Test("A chosen folder is remembered by a new session, with no file yet")
    func chooseFolder() async throws {
        let scratch = try Scratch()
        let session = NativeFileSyncSession(services: try services(), preferences: scratch.preferences, now: Date.init)
        await session.choose(scratch.folder)
        #expect(session.folder != nil)
        #expect(session.fileURL?.lastPathComponent == NativeFileSync.fileName)
        #expect(session.status == .neverUploaded)
        let again = NativeFileSyncSession(services: try services(), preferences: scratch.preferences, now: Date.init)
        await again.load()
        #expect(again.fileURL?.lastPathComponent == NativeFileSync.fileName)
    }

    @Test("Upload writes the sealed bytes, shows up to date, and survives a new session")
    func upload() async throws {
        let scratch = try Scratch()
        let session = NativeFileSyncSession(services: try services(), preferences: scratch.preferences, now: Date.init)
        await session.choose(scratch.folder)
        await session.upload()
        #expect(try Data(contentsOf: scratch.file) == Data("sealed".utf8))
        #expect(session.status == .upToDate)
        #expect(session.state != nil)
        #expect(!session.failed)
        #expect(!session.busy)
        let again = NativeFileSyncSession(services: try services(), preferences: scratch.preferences, now: Date.init)
        await again.load()
        #expect(again.state == session.state)
        #expect(again.status == .upToDate)
    }

    @Test("The nightly copy writes once after each 03:00 and leaves a file from another device alone")
    func uploadIfDue() async throws {
        let scratch = try Scratch()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let night = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 1, hour: 3)))
        func session(at instant: Date, _ sealed: String) throws -> NativeFileSyncSession {
            NativeFileSyncSession(
                services: try services(sealed: Data(sealed.utf8)), preferences: scratch.preferences, now: { instant })
        }
        await (try session(at: night, "none")).uploadIfDue(calendar: calendar)
        #expect(!FileManager.default.fileExists(atPath: scratch.file.path))
        let first = try session(at: night, "first")
        await first.choose(scratch.folder)
        await first.uploadIfDue(calendar: calendar)
        #expect(try Data(contentsOf: scratch.file) == Data("first".utf8))
        await (try session(at: night.addingTimeInterval(3600), "early")).uploadIfDue(calendar: calendar)
        #expect(try Data(contentsOf: scratch.file) == Data("first".utf8))
        await (try session(at: night.addingTimeInterval(86400), "second")).uploadIfDue(calendar: calendar)
        #expect(try Data(contentsOf: scratch.file) == Data("second".utf8))
        try Data("other device".utf8).write(to: scratch.file)
        let blocked = try session(at: night.addingTimeInterval(172_800), "third")
        await blocked.uploadIfDue(calendar: calendar)
        #expect(try Data(contentsOf: scratch.file) == Data("other device".utf8))
        #expect(blocked.needsAttention)
    }

    @Test("A file from before a restore stays until the person uploads")
    func holdsTheFileFromBeforeARestore() async throws {
        let scratch = try Scratch()
        let start = Date(timeIntervalSinceReferenceDate: 800_000_000)
        let before = NativeFileSyncSession(
            services: try services(sealed: Data("before".utf8)), preferences: scratch.preferences, now: { start })
        await before.choose(scratch.folder)
        await before.upload()
        let after = NativeFileSyncSession(
            services: try services(sealed: Data("after".utf8), keptBefore: start.addingTimeInterval(60)),
            preferences: scratch.preferences, now: { start.addingTimeInterval(172_800) })
        async let page: Void = after.load()
        async let nightly: Void = after.uploadIfDue(calendar: .current)
        async let section: Void = after.load()
        _ = await (page, nightly, section)
        #expect(try Data(contentsOf: scratch.file) == Data("before".utf8))
        #expect(after.holdsEarlierRecords && after.needsAttention)
        await after.upload()
        #expect(try Data(contentsOf: scratch.file) == Data("after".utf8))
        #expect(!after.needsAttention)
    }

    @Test("A folder that could not be found is looked up again by the next run")
    func looksUpTheFolderAgain() async throws {
        let scratch = try Scratch()
        let chosen = NativeFileSyncSession(services: try services(), preferences: scratch.preferences, now: Date.init)
        await chosen.choose(scratch.folder)
        let bookmark = scratch.preferences.value(Data.self, forKey: "native.fileSync.folder")
        scratch.preferences.set(Data("unreadable".utf8), forKey: "native.fileSync.folder")
        let session = NativeFileSyncSession(services: try services(), preferences: scratch.preferences, now: Date.init)
        await session.uploadIfDue(calendar: .current)
        #expect(session.folderFailed && session.folder == nil)
        scratch.preferences.set(bookmark, forKey: "native.fileSync.folder")
        await session.uploadIfDue(calendar: .current)
        #expect(!session.needsAttention)
        #expect(try Data(contentsOf: scratch.file) == Data("sealed".utf8))
    }

    @Test("A failed nightly copy is still reported after a restart, until a copy succeeds")
    func failedCopySurvivesRestart() async throws {
        let scratch = try Scratch()
        let failing = NativeFileSyncSession(
            services: try services(failSeal: true), preferences: scratch.preferences, now: Date.init)
        await failing.choose(scratch.folder)
        await failing.uploadIfDue(calendar: .current)
        #expect(failing.needsAttention)
        let again = NativeFileSyncSession(services: try services(), preferences: scratch.preferences, now: Date.init)
        await again.load()
        #expect(again.failed)
        await again.uploadIfDue(calendar: .current)
        #expect(!again.needsAttention)
    }

    @Test("A file changed elsewhere is not overwritten until Replace")
    func changedElsewhere() async throws {
        let scratch = try Scratch()
        let session = NativeFileSyncSession(
            services: try services(sealed: Data("mine".utf8)), preferences: scratch.preferences, now: Date.init)
        await session.choose(scratch.folder)
        await session.upload()
        try Data("other device".utf8).write(to: scratch.file)
        await session.refresh()
        #expect(session.status == .changedElsewhere)
        await session.upload()
        #expect(try Data(contentsOf: scratch.file) == Data("other device".utf8))
        #expect(session.status == .changedElsewhere)
        #expect(!session.failed)
        await session.upload(replacing: true)
        #expect(try Data(contentsOf: scratch.file) == Data("mine".utf8))
        #expect(session.status == .upToDate)
        #expect(!session.failed)
    }

    @Test("A deleted file shows as missing")
    func missing() async throws {
        let scratch = try Scratch()
        let session = NativeFileSyncSession(services: try services(), preferences: scratch.preferences, now: Date.init)
        await session.choose(scratch.folder)
        await session.upload()
        try FileManager.default.removeItem(at: scratch.file)
        await session.refresh()
        #expect(session.status == .missing)
    }

    @Test("A file that exists but cannot be read is never replaced without Replace")
    func unreadable() async throws {
        let scratch = try Scratch()
        let session = NativeFileSyncSession(services: try services(), preferences: scratch.preferences, now: Date.init)
        await session.choose(scratch.folder)
        await session.upload()
        try FileManager.default.removeItem(at: scratch.file)
        try FileManager.default.createDirectory(at: scratch.file, withIntermediateDirectories: false)
        await session.refresh()
        #expect(session.status == .changedElsewhere)
        await session.upload()
        var isFolder: ObjCBool = false
        #expect(FileManager.default.fileExists(atPath: scratch.file.path, isDirectory: &isFolder) && isFolder.boolValue)
    }

    @Test("A failed seal or code sets failed, writes nothing, and a later upload clears it")
    func failures() async throws {
        let scratch = try Scratch()
        let sealFails = NativeFileSyncSession(
            services: try services(failSeal: true), preferences: scratch.preferences, now: Date.init)
        await sealFails.choose(scratch.folder)
        await sealFails.upload()
        #expect(sealFails.failed)
        #expect(!FileManager.default.fileExists(atPath: scratch.file.path))
        #expect(sealFails.state == nil)
        #expect(!sealFails.busy)
        let codeFails = NativeFileSyncSession(
            services: try services(failCode: true), preferences: scratch.preferences, now: Date.init)
        await codeFails.upload()
        #expect(codeFails.failed)
        let works = NativeFileSyncSession(services: try services(), preferences: scratch.preferences, now: Date.init)
        await works.upload()
        #expect(!works.failed)
        #expect(works.status == .upToDate)
    }

    @Test("Forget drops the folder and the state but keeps the file")
    func forget() async throws {
        let scratch = try Scratch()
        let session = NativeFileSyncSession(services: try services(), preferences: scratch.preferences, now: Date.init)
        await session.choose(scratch.folder)
        await session.upload()
        session.forget()
        #expect(session.folder == nil)
        #expect(session.state == nil)
        #expect(session.status == .neverUploaded)
        #expect(FileManager.default.fileExists(atPath: scratch.file.path))
        let again = NativeFileSyncSession(services: try services(), preferences: scratch.preferences, now: Date.init)
        await again.load()
        #expect(again.folder == nil)
    }

    @Test("Choosing a folder again forgets what the earlier folder uploaded")
    func chooseAgainResetsState() async throws {
        let scratch = try Scratch()
        let session = NativeFileSyncSession(services: try services(), preferences: scratch.preferences, now: Date.init)
        await session.choose(scratch.folder)
        await session.upload()
        #expect(session.state != nil)
        await session.choose(scratch.folder)
        #expect(session.state == nil)
        #expect(session.status == .changedElsewhere)
    }

    @Test func aRejectedFolderKeepsTheAcceptedBookmarkAndUpload() async throws {
        let scratch = try Scratch()
        let session = NativeFileSyncSession(services: try services(), preferences: scratch.preferences, now: Date.init)
        await session.choose(scratch.folder)
        await session.upload()
        let previous = try #require(session.state)
        await session.choose(scratch.file)
        #expect(session.folderFailed)
        #expect(session.folder == scratch.folder)
        #expect(session.state == previous)
        let reopened = NativeFileSyncSession(services: try services(), preferences: scratch.preferences, now: Date.init)
        await reopened.load()
        #expect(reopened.state == previous)
        #expect(reopened.status == .upToDate)
    }

    @Test("The code is read on demand, and a failure gives none")
    func code() async throws {
        let scratch = try Scratch()
        let session = NativeFileSyncSession(services: try services(), preferences: scratch.preferences, now: Date.init)
        #expect(await session.code() == Self.code)
        let broken = NativeFileSyncSession(
            services: try services(failCode: true), preferences: scratch.preferences, now: Date.init)
        #expect(await broken.code() == nil)
    }

    @Test("A second upload while one runs is ignored")
    func busyIgnoresSecondUpload() async throws {
        let scratch = try Scratch()
        let gate = UploadGate()
        let counter = SealCounter()
        let code = try NativeBackupRecoveryCode(keyMaterial: Data(repeating: 3, count: 32))
        let session = NativeFileSyncSession(
            services: .init(
                files: NativeSelectedFiles(), stage: NativeRestoreStaging.copy,
                seal: { _ in
                    await counter.increment()
                    await gate.wait()
                    return Data("sealed".utf8)
                },
                code: { code }),
            preferences: scratch.preferences, now: Date.init)
        await session.choose(scratch.folder)
        let first = Task { await session.upload() }
        while !session.busy { await Task.yield() }
        await session.upload()
        await gate.open()
        await first.value
        #expect(await counter.value == 1)
        #expect(!session.busy)
        #expect(session.status == .upToDate)
    }
}

private actor SealCounter {
    private(set) var value = 0
    func increment() { value += 1 }
}

private actor UploadGate {
    private var opened = false
    private var waiter: CheckedContinuation<Void, Never>?
    func wait() async {
        if opened { return }
        await withCheckedContinuation { waiter = $0 }
    }
    func open() { opened = true; waiter?.resume(); waiter = nil }
}

extension NativeFileSyncSessionTests {
    @Test func onlyTheLatestCompletedSelectionCanStartRestore() async throws {
        let scratch = try Scratch()
        var selection = NativeRestoreSelection()
        let original = selection.begin()
        selection.complete(original, file: .init(url: scratch.file), code: "original")
        #expect(selection.canReview)
        let earlier = selection.begin()
        #expect(!selection.canReview && selection.file == nil && selection.code.isEmpty)
        try Data([1]).write(to: scratch.file)
        let first = try await NativeRestoreStaging.copy(from: scratch.folder)
        let later = selection.begin()
        try Data([2]).write(to: scratch.file)
        let second = try await NativeRestoreStaging.copy(from: scratch.folder)
        selection.complete(later, file: second, code: "second")
        selection.complete(earlier, file: first, code: "first")
        selection.cancel(earlier)
        #expect(selection.file === second && selection.code == "second" && selection.canReview)
        let manual = selection.begin()
        selection.complete(manual, file: .init(url: scratch.file))
        #expect(selection.code.isEmpty && !selection.canReview)
        selection.code = "manual"
        #expect(selection.canReview)
    }

    @Test func cancelledHiddenAndFailedSelectionsCannotReviveAnEarlierBackup() throws {
        let scratch = try Scratch()
        var selection = NativeRestoreSelection()
        let cancelled = selection.begin()
        selection.cancel(cancelled)
        selection.complete(cancelled, file: .init(url: scratch.file), code: "cancelled")
        #expect(!selection.canReview && !selection.failed && selection.request == nil)
        let hidden = selection.begin()
        selection.conceal()
        selection.complete(hidden, file: .init(url: scratch.file), code: "hidden")
        #expect(selection.file == nil && selection.code.isEmpty)
        let failed = selection.begin()
        selection.complete(failed, file: nil)
        #expect(selection.failed && !selection.canReview)
        let pending = UUID()
        selection = .init(pendingID: pending)
        selection.code = "resume"
        #expect(selection.pendingID == pending && selection.canReview && !selection.failed)
        selection.conceal()
        #expect(!selection.canReview && selection.code.isEmpty)
    }
}

private struct DelayedFolder: NativeFileSyncAccess {
    let source = NativeSelectedFiles()
    let requested: URL
    let started: UploadGate
    let resume: UploadGate

    func bookmark(_ folder: URL) async throws -> Data {
        if folder == requested {
            await started.open()
            await resume.wait()
        }
        return try await source.bookmark(folder)
    }

    func resolve(_ bookmark: Data) async throws -> URL { try await source.resolve(bookmark) }
    func readSync(in folder: URL) -> NativeFileSyncContent { source.readSync(in: folder) }
    func replaceSync(_ sealed: Data, in folder: URL, after state: NativeFileSyncState?, replacing: Bool) throws {
        try source.replaceSync(sealed, in: folder, after: state, replacing: replacing)
    }
}

extension NativeFileSyncSessionTests {
    @Test func folderChoiceCannotRedirectAnUpload() async throws {
        let old = try Scratch()
        let next = try Scratch()
        let files = DelayedFolder(requested: next.folder, started: UploadGate(), resume: UploadGate())
        let original = Data("earlier".utf8)
        let sealed = Data("new".utf8)
        try original.write(to: old.file)
        let code = try #require(Self.code)
        let session = NativeFileSyncSession(
            services: .init(files: files, stage: NativeRestoreStaging.copy, seal: { _ in sealed }, code: { code }),
            preferences: old.preferences, now: Date.init)
        await session.choose(old.folder)
        #expect(session.status == .changedElsewhere)
        let selecting = Task { await session.choose(next.folder) }
        await files.started.wait()
        #expect(session.busy)
        await #expect(throws: NativeFileSyncError.changedElsewhere) { try await session.restoreFile() }
        await session.upload(replacing: true)
        #expect(try Data(contentsOf: old.file) == original)
        await files.resume.open()
        await selecting.value
        #expect(session.folder == next.folder)
        #expect(session.state == nil)
        await session.upload()
        #expect(try Data(contentsOf: next.file) == sealed)
        #expect(try Data(contentsOf: old.file) == original)
        #expect(session.status == .upToDate)
    }
}
