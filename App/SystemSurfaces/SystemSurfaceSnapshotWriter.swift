import Foundation
import os
import VeyrandiApplication
import VeyrandiCore
import WidgetKit

/// What the host app publishes: the content of the open space, or a reason why there is none.
enum SystemSurfacePublication: Sendable {
    case space(SystemSurfaceSnapshotBuilder.Input)
    case unavailable(SystemSurfaceUnavailableReason, Context)

    struct Context: Sendable {
        let appLocked: Bool
        let day: FinancialDate
        let timeZone: TimeZone
        let now: Date
        let localeIdentifier: String
        let amountsHidden: Bool
        let lockScreenOutput: SystemSurfaceLockScreenOutput
        /// True while the app starts and no book is mounted yet: an action that opened the app still reads the catalog.
        let keepsCatalog: Bool
        let palette: NativePalette
    }
}

/// The written snapshot, with the hidden-projected content that ignores the app lock. The Live Activity and the
/// reminders apply the app lock to that content in their own projections.
struct SystemSurfacePublished: Sendable {
    let snapshot: SystemSurfaceSnapshot
    let content: SystemSurfaceContent?
}

/// The one writer of the snapshot file. It runs off the main actor; the caller cancels an older publication, so the
/// latest one wins.
actor SystemSurfaceSnapshotWriter {
    /// The action catalog follows the gate of the snapshot: the app lock removes it, and hidden mode its amounts.
    private static func writeCatalog(_ input: SystemSurfaceSnapshotBuilder.Input, snapshot: SystemSurfaceSnapshot) {
        guard !input.appLocked else {
            NativeAutomationCatalogStore.write(nil)
            return
        }
        var upcoming: [SystemSurfaceUpcoming.Item] = []
        if case .ready(let content) = snapshot.state { upcoming = content.upcoming.items }
        NativeAutomationCatalogStore.write(
            NativeAutomationCatalog.make(
                book: input.read.ledger, spaceName: input.spaceName, today: input.today, upcoming: upcoming,
                amountsHidden: input.amountsHidden))
    }
    private var controlPalette: NativePalette?

    /// Counts the writes of Hide. A publication that started before a Hide must not write after it: its file
    /// would show amounts again until the next publication.
    private static let hides = OSAllocatedUnfairLock<UInt64>(initialState: 0)

    /// The count that a new publication carries to `publish`.
    nonisolated static var generation: UInt64 { hides.withLock { $0 } }

    func publish(_ publication: SystemSurfacePublication, generation: UInt64) throws -> SystemSurfacePublished {
        let published: SystemSurfacePublished
        switch publication {
        case .space(let input):
            let snapshot = SystemSurfaceSnapshotBuilder.snapshot(input)
            // As the snapshot file: a publication from before a Hide must not write its amounts after it. The
            // check and the write share the lock of Hide. The app lock only removes the catalog, so it always runs.
            Self.hides.withLock { count in
                if input.appLocked || count == generation { Self.writeCatalog(input, snapshot: snapshot) }
            }
            let content: SystemSurfaceContent?
            if case .ready(let ready) = snapshot.state {
                content = ready
            } else {
                content = input.appLocked ? try? SystemSurfaceSnapshotBuilder.content(input) : nil
            }
            published = .init(snapshot: snapshot, content: content)
        case .unavailable(let reason, let context):
            if !context.keepsCatalog { NativeAutomationCatalogStore.write(nil) }
            let snapshot = SystemSurfaceSnapshotBuilder.unavailable(
                reason, appLocked: context.appLocked, day: context.day, timeZone: context.timeZone,
                now: context.now, localeIdentifier: context.localeIdentifier, amountsHidden: context.amountsHidden,
                lockScreenOutput: context.lockScreenOutput, palette: context.palette)
            published = .init(snapshot: snapshot, content: nil)
        }
        try Task.checkCancellation()
        do {
            try write(published.snapshot, generation: generation)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            // A failed write must not leave older, less private content readable: remove the previous snapshot.
            removeSnapshot()
        }
        return published
    }

    /// Builds and writes the snapshot of `publication` at once on the caller's actor, for Hide. It writes the file
    /// only; the action catalog and the Live Activity follow with the next ordinary publication.
    nonisolated static func writeNow(_ publication: SystemSurfacePublication) {
        let snapshot: SystemSurfaceSnapshot
        switch publication {
        case .space(let input): snapshot = SystemSurfaceSnapshotBuilder.snapshot(input)
        case .unavailable(let reason, let context):
            snapshot = SystemSurfaceSnapshotBuilder.unavailable(
                reason, appLocked: context.appLocked, day: context.day, timeZone: context.timeZone,
                now: context.now, localeIdentifier: context.localeIdentifier, amountsHidden: context.amountsHidden,
                lockScreenOutput: context.lockScreenOutput, palette: context.palette)
        }
        guard let container = SystemSurfaceSnapshotReader.containerURL(),
            let data = try? SystemSurfaceSnapshotFile.encode(snapshot)
        else { return }
        let url = SystemSurfaceSnapshotFile.url(in: container)
        hides.withLock { count in
            count += 1
            let options: Data.WritingOptions = [.atomic, .completeFileProtectionUntilFirstUserAuthentication]
            if (try? data.write(to: url, options: options)) == nil { try? FileManager.default.removeItem(at: url) }
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func removeSnapshot() {
        guard let container = SystemSurfaceSnapshotReader.containerURL() else { return }
        try? FileManager.default.removeItem(at: SystemSurfaceSnapshotFile.url(in: container))
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// An unsigned build has no App Group container, so it writes nothing.
    private func write(_ snapshot: SystemSurfaceSnapshot, generation: UInt64) throws {
        guard let container = SystemSurfaceSnapshotReader.containerURL() else { return }
        let url = SystemSurfaceSnapshotFile.url(in: container)
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
        let data = try SystemSurfaceSnapshotFile.encode(snapshot)
        try Task.checkCancellation()
        try Self.hides.withLock { count in
            // Hide wrote a newer, more private snapshot while this one was built.
            guard count == generation else { throw CancellationError() }
            try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        }
        WidgetCenter.shared.reloadAllTimelines()
        // The Add control reads its tint when it reloads, and the palette is all that it reads.
        if controlPalette != snapshot.palette {
            controlPalette = snapshot.palette
            ControlCenter.shared.reloadControls(ofKind: "dev.po4yka.veyrandi.add")
        }
    }
}
