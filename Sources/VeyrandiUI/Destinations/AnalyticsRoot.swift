#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct AnalyticsRoot: View {
        @Environment(\.nativeAnalytics) private var analytics
        @Environment(ShellState.self) private var shell
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.amountsHidden) private var hidden

        @ViewBuilder private func singleCategory(_ report: NativeAnalyticsReport) -> some View {
            if report.categories.count == 1, let category = report.categories.first {
                Section {
                    NavigationLink(
                        value: ShellRoute.analytics(
                            .categoryRecords(categoryID: category.categoryID?.rawValue, filtered: false)
                        )
                    ) {
                        if hidden {
                            Text.shell("Category")
                        } else if let name = category.name {
                            Text(verbatim: name)
                        } else {
                            Text.shell("Uncategorized")
                        }
                    }
                    .accessibilityIdentifier("native.analytics.singleCategory")
                }
            }
        }

        var body: some View {
            List {
                NativeRootHeader(period: analytics.map { AnyView(NativeAnalyticsRootPeriodRow(session: $0)) })
                if let analytics { NativeAnalyticsLead(session: analytics).lumenOpenRows() }
                Group {
                    if let analytics {
                        if let report = analytics.report {
                            if let comparison = report.comparison {
                                NativeAnalyticsWeekCard(comparison: comparison)
                            }
                            singleCategory(report)
                        }
                        if shell.capturedSpace.isPersonal {
                            NativeAnalyticsInsights()
                        }
                        Section {
                            NativeAnalyticsReportRows(report: analytics.report)
                            NativePlacesRootRow(session: analytics)
                            if shell.capturedSpace.isPersonal {
                                NativeStoryRows(today: ledger.financialDay(referenceDate))
                                NavigationLink(value: ledger.spaceID.overviewRoute(in: .analytics, .trips)) {
                                    Text.shell("Trips and events")
                                }
                                .accessibilityIdentifier("native.analytics.trips")
                            }
                        } header: {
                            Text.shell("Reports").foregroundStyle(Lumen.secondaryInk)
                        }
                        NativeAnalyticsPurchaseRows()
                        if analytics.holdsImportedHistory { NativeImportedHistorySwitch() }
                    }
                }
                .lumenListRows()
            }
            .accessibilityIdentifier("native.analytics.results")
            .transformPreference(NativeRootPeriodName.self) { name in
                if analytics == nil { name = "" }
            }
            .rootChrome(for: .analytics)
        }
    }

    private struct NativeImportedHistorySwitch: View {
        @Environment(\.nativeDevicePreferences) private var preferences

        var body: some View {
            Section {
                Toggle(isOn: Bindable(preferences).includesImportedHistory) {
                    Text.shell("Include imported history")
                }
                .accessibilityIdentifier("native.analytics.importedHistory")
            } footer: {
                Text.shell("Records that an agent added from earlier sources. Overview always counts them.")
                    .foregroundStyle(Lumen.secondaryInk)
            }
        }
    }
#endif
