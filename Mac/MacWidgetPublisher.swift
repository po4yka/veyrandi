import Foundation
import VeyrandiApplication
import VeyrandiCore
import WidgetKit

@MainActor
final class MacWidgetPublisher {
    struct Source: Equatable {
        let basis: CalculationReadBasis
        let name: String
        let currency: NativeCurrencyPreferences
        let overview: NativeOverviewState?
        let today: FinancialDate
        let locale: Locale
        let timeZone: TimeZone
        let masked: Bool
    }

    private var source: Source?
    private var initialized = false
    private var work: Task<Void, Never>?
    private let location: URL?
    private let reload: () -> Void

    init(container: URL?, reload: @escaping () -> Void) {
        location = container.map { SystemSurfaceSnapshotFile.url(in: $0) }
        self.reload = reload
    }

    static let shared = MacWidgetPublisher(
        container: liveContainer, reload: { WidgetCenter.shared.reloadAllTimelines() })

    static let liveContainer: URL? = {
        guard ProcessInfo.processInfo.environment["VEYRANDI_MAC_TEST_BOOK"] == nil else { return nil }
        return SystemSurfaceSnapshotReader.containerURL()
    }()

    func update(_ next: Source?, read: FinancialEngineRead?) {
        guard let location, !initialized || next != source else { return }
        initialized = true
        work?.cancel()
        let previous = source
        source = next
        if previous?.basis.spaceID != next?.basis.spaceID || previous?.basis.principal != next?.basis.principal
            || previous?.basis.storeID != next?.basis.storeID || previous?.masked != next?.masked
            || previous?.basis.accessRevision != next?.basis.accessRevision || next == nil
        {
            invalidate(location)
        }
        guard let next, let read, next.basis == read.basis else { return }
        work = Task {
            do {
                let data = try await Self.encode(next, read: read)
                try Task.checkCancellation()
                guard source == next else { return }
                try FileManager.default.createDirectory(
                    at: location.deletingLastPathComponent(), withIntermediateDirectories: true,
                    attributes: [.posixPermissions: 0o700])
                try data.write(to: location, options: .atomic)
                reload()
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled else { return }
                source = nil
                invalidate(location)
                NativeFailureLog.record("Mac widget publication", error)
            }
        }
    }

    func finish() async { await work?.value }

    private func invalidate(_ location: URL) {
        do {
            try FileManager.default.removeItem(at: location)
        } catch CocoaError.fileNoSuchFile {
        } catch {
            NativeFailureLog.record("Mac widget removal", error)
        }
        reload()
    }

    @concurrent private static func encode(_ source: Source, read: FinancialEngineRead) async throws -> Data {
        try await SystemSurfaceSnapshotFile.encode(snapshot(source, read: read))
    }

    @concurrent static func snapshot(
        _ source: Source, read: FinancialEngineRead
    ) async throws -> SystemSurfaceSnapshot {
        guard read.basis == source.basis else { throw DomainValidationError.conflict }
        let preferences = source.currency
        let currency = try NativeCurrencyPreferences(
            reportingCurrency: preferences.reportingCurrency ?? read.ledger.units.first?.currency,
            facts: preferences.facts, feedState: preferences.feedState, revision: preferences.revision)
        let input = SystemSurfaceSnapshotBuilder.Input(
            read: read, spaceName: source.name, currency: currency, overview: source.overview,
            today: source.today, firstWeekday: source.locale.calendar.firstWeekday,
            timeZone: source.timeZone, now: Date(), localeIdentifier: source.locale.identifier,
            amountsHidden: source.masked, appLocked: false)
        let snapshot = SystemSurfaceSnapshotBuilder.snapshot(input)
        try Task.checkCancellation()
        return snapshot
    }
}

extension SystemSurfaceSnapshot {
    func macReminders(_ preferences: SystemSurfacePreferences) -> [SystemSurfaceDueReminder] {
        guard case .ready(let content) = state else { return [] }
        return SystemSurfaceDueReminder.reminders(
            content, day: day, amountsHidden: amountsHidden,
            appLocked: false, showAmounts: false, plan: .init(preferences))
    }
}
