import Foundation
import os
import VeyrandiApplication
import VeyrandiCore
import WidgetKit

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
        let keepsCatalog: Bool
        let palette: NativePalette
        let lifeTime: SystemSurfaceLifeTimeSource?
    }

    var lifeTime: SystemSurfaceLifeTimeSource? {
        switch self {
        case .space(let input): input.lifeTime
        case .unavailable(_, let context): context.lifeTime
        }
    }
}

struct SystemSurfacePublished: Sendable {
    let snapshot: SystemSurfaceSnapshot
    let content: SystemSurfaceContent?
    let lifeTime: SystemSurfaceLifeTime?
}

actor SystemSurfaceSnapshotWriter {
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
    private let reload: @Sendable () -> Void

    init(reload: @escaping @Sendable () -> Void) {
        self.reload = reload
    }

    private static let publications = OSAllocatedUnfairLock<UInt64>(initialState: 0)

    nonisolated static var generation: UInt64 { publications.withLock { $0 } }

    func publish(_ publication: SystemSurfacePublication, generation: UInt64) throws -> SystemSurfacePublished {
        let published: SystemSurfacePublished
        switch publication {
        case .space(let input):
            let (snapshot, lifeTime) = SystemSurfaceSnapshotBuilder.published(input)
            try Self.publications.withLock { count in
                guard count == generation else { throw CancellationError() }
                Self.writeCatalog(input, snapshot: snapshot)
            }
            let content: SystemSurfaceContent?
            if case .ready(let ready) = snapshot.state {
                content = ready
            } else {
                content = Self.lockedContent(input)
            }
            published = .init(snapshot: snapshot, content: content, lifeTime: lifeTime)
        case .unavailable(let reason, let context):
            try Self.publications.withLock { count in
                guard count == generation else { throw CancellationError() }
                if !context.keepsCatalog { NativeAutomationCatalogStore.write(nil) }
            }
            let snapshot = SystemSurfaceSnapshotBuilder.unavailable(
                reason, appLocked: context.appLocked, day: context.day, timeZone: context.timeZone,
                now: context.now, localeIdentifier: context.localeIdentifier, amountsHidden: context.amountsHidden,
                palette: context.palette, lifeTime: context.lifeTime)
            let lifeTime = SystemSurfaceLifeTime.values(
                context.lifeTime, report: nil, period: nil, today: context.day,
                withheld: context.amountsHidden || context.appLocked)
            published = .init(snapshot: snapshot, content: nil, lifeTime: lifeTime)
        }
        try Task.checkCancellation()
        do {
            try write(published.snapshot, generation: generation)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            Self.publications.withLock { count in
                if count == generation { Self.removeSnapshot() }
            }
            reload()
        }
        return published
    }

    nonisolated static func invalidate(reload: () -> Void) {
        publications.withLock { count in
            count &+= 1
            NativeAutomationCatalogStore.write(nil)
            removeSnapshot()
        }
        reload()
    }

    private static func lockedContent(_ input: SystemSurfaceSnapshotBuilder.Input) -> SystemSurfaceContent? {
        guard input.appLocked else { return nil }
        do {
            return try SystemSurfaceSnapshotBuilder.content(input)
        } catch {
            NativeFailureLog.record("system surface locked content", error)
            return nil
        }
    }

    private nonisolated static func removeSnapshot() {
        guard let container = SystemSurfaceSnapshotReader.containerURL() else { return }
        do {
            try FileManager.default.removeItem(at: SystemSurfaceSnapshotFile.url(in: container))
        } catch let error as CocoaError where error.code == .fileNoSuchFile || error.code == .fileReadNoSuchFile {
            return
        } catch {
            NativeFailureLog.record("system surface snapshot remove", error)
        }
    }

    private func write(_ snapshot: SystemSurfaceSnapshot, generation: UInt64) throws {
        guard let container = SystemSurfaceSnapshotReader.containerURL() else { return }
        let url = SystemSurfaceSnapshotFile.url(in: container)
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
        let data = try SystemSurfaceSnapshotFile.encode(snapshot)
        try Task.checkCancellation()
        try Self.publications.withLock { count in
            guard count == generation else { throw CancellationError() }
            try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        }
        reload()
        if controlPalette != snapshot.palette {
            controlPalette = snapshot.palette
            ControlCenter.shared.reloadControls(ofKind: "dev.po4yka.veyrandi.add")
        }
    }
}
