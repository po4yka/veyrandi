#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Dated reports resolve their exact totals and source records from the accepted local ledger.
    struct AnalyticsRoot: View {
        @Environment(\.nativeAnalytics) private var analytics
        @Environment(ShellState.self) private var shell
        @Environment(NativeLedgerSession.self) private var ledger

        var body: some View {
            List {
                NativeRootHeader(period: analytics.map { AnyView(NativeAnalyticsRootPeriodRow(session: $0)) })
                // The lead is one figure: it sits on the open page.
                if let analytics { NativeAnalyticsLead(session: analytics).lumenOpenRows() }
                Group {
                    if let analytics {
                        if let report = analytics.report {
                            if let comparison = report.comparison {
                                NativeAnalyticsWeekCard(comparison: comparison)
                            }
                            Section {
                                NativeOverviewCategoryBreakdown(
                                    categories: report.categories, fullList: true
                                ) { .analytics(.categoryRecords(categoryID: $0.categoryID?.rawValue, filtered: false)) }
                            }
                        }
                        if shell.capturedSpace.isPersonal {
                            NativeAnalyticsInsights()
                        }
                        Section {
                            NativeAnalyticsReportRows(report: analytics.report)
                            NativePlacesRootRow(session: analytics)
                            if shell.capturedSpace.isPersonal {
                                NativeStoryRows()
                                NavigationLink(value: ledger.spaceID.overviewRoute(in: .analytics, .trips)) {
                                    Text.shell("Trips and events")
                                }
                                .accessibilityIdentifier("native.analytics.trips")
                            }
                        } header: {
                            Text.shell("Reports").foregroundStyle(Lumen.secondaryInk)
                        }
                        NativeAnalyticsPurchaseRows()
                    }
                }
                .lumenListRows()
            }
            .accessibilityIdentifier("native.analytics.results")
            // No session gives no row: the collapsed bar shows no period.
            .transformPreference(NativeRootPeriodName.self) { name in
                if analytics == nil { name = "" }
            }
            .rootChrome(for: .analytics)
        }
    }
#endif
