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
        @Environment(\.horizontalSizeClass) private var widthClass
        @Environment(\.nativeRootColumns) private var split
        @State private var column = EdgeInsets()

        private var margins: EdgeInsets? { widthClass == .regular && !split ? column : nil }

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
                            Text.shell("No category")
                        }
                    }
                    .accessibilityIdentifier("native.analytics.singleCategory")
                }
            }
        }

        var body: some View {
            NativeRootColumns(identifier: "native.analytics.results") {
                NativeRootHeader(period: analytics.map { AnyView(NativeAnalyticsRootPeriodRow(session: $0)) })
                if let analytics {
                    NativeAnalyticsLead(session: analytics).lumenOpenRows()
                        .listSectionMargins(.leading, margins?.leading)
                        .listSectionMargins(.trailing, margins?.trailing)
                    if let report = analytics.report {
                        Group {
                            if let comparison = report.comparison {
                                NativeAnalyticsWeekCard(comparison: comparison)
                            }
                            singleCategory(report)
                        }
                        .lumenListRows()
                        .listSectionMargins(.leading, margins?.leading)
                        .listSectionMargins(.trailing, margins?.trailing)
                    }
                }
            } secondary: {
                if let analytics {
                    Group {
                        if shell.capturedSpace.isPersonal {
                            NativeAnalyticsInsights()
                        }
                        Section {
                            NativeAnalyticsReportRows(report: analytics.report)
                            NativePlacesRootRow(session: analytics)
                            if shell.capturedSpace.isPersonal {
                                NativeStoryRows(today: ledger.financialDay(referenceDate))
                                NativeTripsRootRow(today: ledger.financialDay(referenceDate))
                            }
                        } header: {
                            Text.shell("Reports").foregroundStyle(Lumen.secondaryInk)
                        }
                        NativeAnalyticsPurchaseRows()
                        if analytics.holdsImportedHistory { NativeImportedHistorySwitch() }
                    }
                    .lumenListRows()
                    .listSectionMargins(.leading, margins?.leading)
                    .listSectionMargins(.trailing, margins?.trailing)
                }
            }
            .onGeometryChange(for: EdgeInsets.self) { proxy in
                let side = max(0, (proxy.size.width - NativeReadableColumn.pageWidth) / 2) + 20
                return EdgeInsets(
                    top: 0, leading: proxy.safeAreaInsets.leading + side,
                    bottom: 0, trailing: proxy.safeAreaInsets.trailing + side)
            } action: {
                column = $0
            }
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
