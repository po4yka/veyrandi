import Foundation
import Observation
import VeyrandiApplication
import VeyrandiCore

@MainActor @Observable
final class NativeAnalyticsSession {
    var range = NativeAnalyticsRange.month
    var anchor: FinancialDate?
    var filter = NativeAnalyticsFilter()
    private var result: NativeAnalyticsResult?
    private var filtered: NativeAnalyticsReport?
    private var filteredBy: NativeAnalyticsFilter?
    private(set) var failed = false
    var report: NativeAnalyticsReport? { result?.report }
    var input: NativeAnalyticsInput? { result?.input }
    var placesSummary: NativePlacesReport? { result?.places }
    var holdsImportedHistory: Bool { result?.holdsImportedHistory == true }
    @ObservationIgnored private var request: UUID?
    #if os(iOS)
        @ObservationIgnored let places = NativePlacesSession()
    #endif
    @ObservationIgnored let snapshots = NativeOverviewSnapshotSession()

    var categoriesReport: NativeAnalyticsReport? {
        filter.isEmpty ? report : (filteredBy == filter ? filtered : nil)
    }

    func reload(
        _ selection: NativeAnalyticsInput?,
        calculate: @Sendable (NativeAnalyticsInput) async throws -> NativeAnalyticsResult
    ) async {
        guard !Task.isCancelled else { return }
        let id = UUID()
        request = id
        failed = false
        if selection != input {
            result = nil
            snapshots.publish(nil)
        }
        filtered = nil
        filteredBy = nil
        guard let selection else { return }
        let filter = filter
        do {
            if result == nil {
                let answer = try await calculate(selection)
                guard request == id, !Task.isCancelled else { return }
                guard answer.input == selection else { throw DomainValidationError.conflict }
                result = answer
                snapshots.publish(answer.snapshot)
            }
            guard let result, !filter.isEmpty else { return }
            let narrowed = try await offMainActor { try result.filtered(by: filter) }
            guard request == id, !Task.isCancelled, filter == self.filter else { return }
            filteredBy = filter
            filtered = narrowed
        } catch {
            if request == id, !Task.isCancelled { failed = true }
        }
    }
}

#if os(iOS)
    import SwiftUI

    extension EnvironmentValues {
        @Entry var nativeAnalytics: NativeAnalyticsSession?
    }

    struct NativeAnalyticsStackScope<Content: View>: View {
        @ViewBuilder let content: Content
        @Environment(NativeLedgerSession.self) private var ledger: NativeLedgerSession?
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(ShellState.self) private var shell: ShellState?
        @Environment(\.nativeDevicePreferences) private var devicePreferences
        @State private var session = NativeAnalyticsSession()

        private var today: FinancialDate? {
            ledger?.financialDay(referenceDate ?? shell?.now)
        }
        private var firstWeekday: Int {
            NativeAnalyticsSession.firstWeekday(referenceDate: referenceDate, locale: locale)
        }

        private var input: NativeAnalyticsInput? {
            guard let read = ledger?.financialRead, let preferences = currency?.value,
                let reporting = preferences.reportingCurrency, let today,
                let scope = NativeAnalyticsScope.ifValid(
                    range: session.range, containing: session.anchor ?? today, firstWeekday: firstWeekday)
            else { return nil }
            return .init(
                read: read, scope: scope, today: today, reportingCurrency: reporting, rates: preferences.activeRates,
                includesImported: devicePreferences.includesImportedHistory)
        }

        private struct Key: Hashable {
            let input: NativeAnalyticsInput?
            let filter: NativeAnalyticsFilter
        }

        var body: some View {
            content
                .environment(\.nativeAnalytics, session)
                .environment(\.nativeOverviewRouteRoot, .analytics)
                .nativeOverviewSnapshots(session.snapshots)
                .task(id: Key(input: input, filter: session.filter)) {
                    let now = ledger?.now
                    await session.reload(now == nil ? nil : input) { value in
                        guard let now else { throw DomainValidationError.missingReference("ledger clock") }
                        return try await offMainActor { try NativeAnalyticsResult(input: value, instant: now()) }
                    }
                }
        }
    }
#endif
