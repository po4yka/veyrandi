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
        @ObservationIgnored let places = NativePlacesSession()
        @ObservationIgnored let snapshots = NativeOverviewSnapshotSession()

        var categoriesReport: NativeAnalyticsReport? {
            filter.isEmpty ? report : (filteredBy == filter ? filtered : nil)
        }

        func reload(_ input: NativeAnalyticsInput?, keeping: Bool) async {
            failed = false
            self.input = input
            if !keeping { report = nil; filtered = nil; placesSummary = nil; snapshots.publish(nil) }
            guard let input else { return }
            let filter = filter
            let filteredInput = NativeAnalyticsInput(
                read: input.read, scope: input.scope, today: input.today, reportingCurrency: input.reportingCurrency,
                rates: input.rates, filter: filter)
            let calculation = Task.detached(priority: .userInitiated) {
                try Task.checkCancellation()
                let lead = try NativeAnalyticsProjection.calculate(input)
                let narrowed = filter.isEmpty ? nil : try NativeAnalyticsProjection.calculate(filteredInput)
                let query = try NativeOverviewQuery(
                    period: input.scope.chartPeriod(today: input.today), today: input.today,
                    firstWeekday: input.scope.firstWeekday, reportingCurrency: input.reportingCurrency,
                    rates: input.rates, valuationInstant: Date(), timeZone: .current)
                let snapshot = try NativeOverviewProjection.calculate(read: input.read, query: query)
                let places = try NativePlacesProjection.calculate(input, places: input.read.ledger.catalog.places)
                return (lead, narrowed, snapshot, places)
            }
            do {
                let (lead, narrowed, snapshot, places) = try await withTaskCancellationHandler {
                    try await calculation.value
                } onCancel: {
                    calculation.cancel()
                }
                try Task.checkCancellation()
                report = lead; filtered = narrowed; filteredBy = filter; snapshots.publish(snapshot)
                placesSummary = places
            } catch {
                if !Task.isCancelled {
                    failed = true; report = nil; filtered = nil; placesSummary = nil; snapshots.publish(nil)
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
        @State private var session = NativeAnalyticsSession()
        @State private var loaded: NativeAnalyticsInput?

        private var today: FinancialDate? { NativeFinancialDay.from(referenceDate ?? shell?.now ?? Date()) }
        private var firstWeekday: Int {
            NativeAnalyticsSession.firstWeekday(referenceDate: referenceDate, locale: locale)
        }

        private var input: NativeAnalyticsInput? {
            guard let read = ledger?.financialRead, let preferences = currency?.value,
                let reporting = preferences.reportingCurrency, let today,
                let scope = try? NativeAnalyticsScope(
                    range: session.range, containing: session.anchor ?? today, firstWeekday: firstWeekday)
            else { return nil }
            return .init(
                read: read, scope: scope, today: today, reportingCurrency: reporting, rates: preferences.activeRates)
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
                    await session.reload(input, keeping: keeping)
                }
        }
    }
#endif
