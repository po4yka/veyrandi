#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeAnalyticsStackScope<Content: View>: View {
        @ViewBuilder let content: Content
        @Environment(NativeLedgerSession.self) private var ledger: NativeLedgerSession?
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(ShellState.self) private var shell: ShellState?
        @Environment(\.nativeDevicePreferences) private var devicePreferences
        @State private var session = NativeAnalyticsSession()
        @Namespace private var categoryZoom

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

        private var shellMonth: NativeStoryMonth? {
            guard let shell else { return nil }
            let day = NativeFinancialDay.from(shell.month(reference: referenceDate))
            return day.map(NativeStoryMonth.init(containing:))
        }

        private func followShellMonth() {
            guard session.range == .month, let shellMonth, let today,
                NativeStoryMonth(containing: session.anchor ?? today) != shellMonth
            else { return }
            let first = FinancialDate(checkedYear: shellMonth.year, month: shellMonth.month, day: 1)
            session.select(anchor: first ?? today)
        }

        private func publishMonth() {
            guard session.range == .month, let shell, let anchor = session.anchor,
                NativeStoryMonth(containing: anchor) != shellMonth,
                let date = NativeStoryMonth(containing: anchor).displayDate(in: .current)
            else { return }
            shell.selectMonth(date)
        }

        var body: some View {
            content
                .environment(\.nativeAnalytics, session)
                .environment(\.nativeCategoryZoom, categoryZoom)
                .environment(\.nativeOverviewRouteRoot, .analytics)
                .nativeOverviewSnapshots(session.snapshots)
                .onChange(of: shell?.selectedMonth, initial: true) { followShellMonth() }
                .onChange(of: session.range) { followShellMonth() }
                .onChange(of: session.anchor) { publishMonth() }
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
