#if os(iOS)
    import Foundation
    import Observation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    @MainActor @Observable
    final class NativeAnalyticsSession {
        var range = NativeAnalyticsRange.month
        var anchor: FinancialDate?
        var filter = NativeAnalyticsFilter()
        private(set) var report: NativeAnalyticsReport?
        private(set) var filtered: NativeAnalyticsReport?
        private var filteredBy: NativeAnalyticsFilter?
        private(set) var failed = false
        private(set) var input: NativeAnalyticsInput?
        private(set) var placesSummary: NativePlacesReport?
        private(set) var holdsImportedHistory = false
        @ObservationIgnored let places = NativePlacesSession()
        @ObservationIgnored let snapshots = NativeOverviewSnapshotSession()

        var categoriesReport: NativeAnalyticsReport? {
            filter.isEmpty ? report : (filteredBy == filter ? filtered : nil)
        }

        func reload(_ input: NativeAnalyticsInput?, keeping: Bool, now: (@Sendable () -> Date)?) async {
            failed = false
            self.input = input
            if !keeping {
                report = nil; filtered = nil; placesSummary = nil; holdsImportedHistory = false
                snapshots.publish(nil)
            }
            guard let input, let now else { return }
            let filter = filter
            let filteredInput = NativeAnalyticsInput(
                read: input.read, scope: input.scope, today: input.today, reportingCurrency: input.reportingCurrency,
                rates: input.rates, filter: filter, includesImported: input.includesImported)
            do {
                let (lead, narrowed, snapshot, places, history) = try await offMainActor {
                    try Task.checkCancellation()
                    let lead = try NativeAnalyticsProjection.calculate(input)
                    let narrowed = filter.isEmpty ? nil : try NativeAnalyticsProjection.calculate(filteredInput)
                    let query = try NativeOverviewQuery(
                        period: input.scope.chartPeriod(today: input.today), today: input.today,
                        firstWeekday: input.scope.firstWeekday, reportingCurrency: input.reportingCurrency,
                        rates: input.rates, valuationInstant: now(), timeZone: .current,
                        includesImported: input.includesImported)
                    let snapshot = try NativeOverviewProjection.calculate(read: input.read, query: query)
                    let places = try NativePlacesProjection.calculate(input, places: input.read.ledger.catalog.places)
                    let history = input.read.ledger.events.contains {
                        $0.metadata.state.isActive && $0.origin?.imported != nil
                    }
                    return (lead, narrowed, snapshot, places, history)
                }
                try Task.checkCancellation()
                report = lead; filtered = narrowed; filteredBy = filter; snapshots.publish(snapshot)
                placesSummary = places; holdsImportedHistory = history
            } catch {
                if !Task.isCancelled {
                    failed = true; report = nil; filtered = nil; placesSummary = nil; holdsImportedHistory = false
                    snapshots.publish(nil)
                }
            }
        }
    }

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
        @State private var loaded: NativeAnalyticsInput?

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
                    let keeping =
                        loaded?.scope == input?.scope && loaded?.reportingCurrency == input?.reportingCurrency
                    loaded = input
                    await session.reload(input, keeping: keeping, now: ledger?.now)
                }
        }
    }
#endif
