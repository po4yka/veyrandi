#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The page of an Analytics report. It reads the session of the stack and resolves its subject from the current
    /// result, so a recalculation refreshes the page. A missing result or subject shows the recovery page.
    struct NativeAnalyticsRouteView: View {
        let route: AnalyticsRoute
        @Environment(\.nativeAnalytics) private var analytics
        @Environment(\.nativePurchases) private var purchases

        var body: some View {
            if let analytics {
                switch route {
                case .cashFlow: NativeAnalyticsCashFlowPage(session: analytics)
                case .categories: NativeAnalyticsCategoriesPage(session: analytics)
                case .weekOverWeek: NativeAnalyticsComparisonPage(comparison: analytics.report?.comparison)
                case let .comparisonCategory(id):
                    records(
                        analytics.report?.comparison?.contributions.first { $0.categoryID?.rawValue == id }?.events,
                        title: "Category")
                case let .categoryRecords(id, filtered):
                    records(
                        (filtered ? analytics.categoriesReport : analytics.report)?.categories
                            .first { $0.categoryID?.rawValue == id }?.eventIDs,
                        title: "Category")
                case let .periodRecords(start, end):
                    records(
                        analytics.report?.rows.first { $0.period.start == start && $0.period.end == end }?.events,
                        title: "Operations")
                case .purchasePatterns:
                    if let purchases, purchases.loaded {
                        NativePurchasePatternsPage(session: purchases).lumenPage()
                    } else {
                        NativeOverviewRouteUnavailable()
                    }
                case .places: NativePlacesPage(analytics: analytics)
                case .placesNotOnMap:
                    if let report = analytics.places.report {
                        NativePlacesNotOnMapPage(report: report)
                    } else {
                        NativeOverviewRouteUnavailable()
                    }
                case let .placesRecords(source):
                    records(placesEvents(source, in: analytics.places.report), title: "Places")
                case .askAI, .historyRun, .monthStory, .overview: NativeOverviewRouteUnavailable()
                }
            } else {
                NativeOverviewRouteUnavailable()
            }
        }

        private func placesEvents(
            _ source: PlacesRecordSource, in report: NativePlacesReport?
        ) -> [EntityID<LedgerEvent>]? {
            switch source {
            case let .place(id): report?.places.first { $0.id.rawValue == id }?.events
            case .noPlace: report?.noPlace.events
            case .noMapPosition: report?.noMapPosition.events
            }
        }

        @ViewBuilder private func records(_ events: [EntityID<LedgerEvent>]?, title: String) -> some View {
            if let events {
                NativeOverviewSourceRecords(eventIDs: Set(events), title: title).lumenPage()
            } else {
                NativeOverviewRouteUnavailable()
            }
        }
    }

    /// The Cash flow report: the scope, its figures, the Over time and Flow component of Overview, and its periods.
    struct NativeAnalyticsCashFlowPage: View {
        let session: NativeAnalyticsSession
        @Environment(\.locale) private var locale
        @State private var motion = NativeOverviewChartMotion()

        var body: some View {
            List {
                Group {
                    if let report = session.report {
                        Section {
                            Text(verbatim: OverviewPresentation.period(report.covered, locale: locale))
                                .font(.subheadline).foregroundStyle(OverviewColors.secondaryLabel)
                            figure("Income", report.income, estimated: report.estimate.income)
                            figure("Expense", report.expense, estimated: report.estimate.expense)
                            figure("Difference", report.difference, estimated: report.estimate.difference, signed: true)
                        }
                        if let snapshot = session.snapshots.snapshot {
                            Section {
                                NativeOverviewCashFlow(
                                    snapshot: snapshot, lead: false, showSummary: false, motion: motion
                                )
                                .listRowInsets(.init()).listRowBackground(Color.clear)
                            } header: {
                                Text(verbatim: OverviewPresentation.period(snapshot.query.period, locale: locale))
                                    .foregroundStyle(Lumen.secondaryInk)
                            }
                        }
                        periods(report)
                    } else if session.failed {
                        Text.shell("The report could not be calculated. Check its source and period.")
                    } else {
                        ProgressView()
                    }
                }
                .lumenListRows()
            }
            .accessibilityIdentifier("native.analytics.cashFlow")
            .lumenPage()
            .navigationTitle(Text.shell("Cash flow")).toolbarTitleDisplayMode(.inline)
        }

        private func periods(_ report: NativeAnalyticsReport) -> some View {
            Section {
                ForEach(report.rows, id: \.period) { row in
                    NavigationLink(
                        value: ShellRoute.analytics(.periodRecords(start: row.period.start, end: row.period.end))
                    ) {
                        periodRow(row)
                    }
                }
            } header: {
                Group {
                    if report.rowsAreDays { Text.shell("By day") } else { Text.shell("By week") }
                }
                .foregroundStyle(Lumen.secondaryInk)
            }
        }

        private func figure(
            _ title: LocalizedStringKey, _ value: ExactQuantity?, estimated: Bool, signed: Bool = false
        ) -> some View {
            LabeledContent {
                OverviewAmount(money: OverviewPresentation.money(value), signed: signed, estimated: estimated)
            } label: {
                Text.shell(title)
            }
        }

        private func periodRow(_ row: NativeAnalyticsPeriodRow) -> some View {
            LabeledContent {
                OverviewAmount(
                    money: OverviewPresentation.money(row.difference), signed: true, estimated: row.estimate.difference)
            } label: {
                Text(verbatim: OverviewPresentation.period(row.period, locale: locale))
                HStack(spacing: 12) {
                    Text.shell("Expense")
                    OverviewAmount(money: OverviewPresentation.money(row.expense), estimated: row.estimate.expense)
                    Text.shell("Income")
                    OverviewAmount(money: OverviewPresentation.money(row.income), estimated: row.estimate.income)
                }
                .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
            }
        }
    }

    /// The comparison of two complete weeks. A scope with no complete comparison says so and shows no figure.
    struct NativeAnalyticsComparisonPage: View {
        let comparison: NativeAnalyticsWeekComparison?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            List {
                Group {
                    if let comparison, !hidden {
                        Section {
                            Text(verbatim: NativeAnalyticsText.sentence(comparison, locale: locale))
                            week(comparison.first, comparison.firstTotal, estimated: comparison.isEstimated)
                            week(comparison.second, comparison.secondTotal, estimated: comparison.isEstimated)
                            Text.shell("Net expense of two complete weeks, by financial date.")
                                .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                        }
                        Section {
                            ForEach(comparison.contributions, id: \.self) { row in
                                NavigationLink(
                                    value: ShellRoute.analytics(
                                        .comparisonCategory(categoryID: row.categoryID?.rawValue))
                                ) {
                                    contribution(row)
                                }
                            }
                        } header: {
                            Text.shell("Category contributions to change").foregroundStyle(Lumen.secondaryInk)
                        } footer: {
                            Text.shell("Second week minus first week").foregroundStyle(Lumen.secondaryInk)
                        }
                    } else if hidden {
                        Text.shell("Amounts are hidden")
                    } else {
                        Text.shell("No complete comparison is available in this scope.")
                            .accessibilityIdentifier("native.analytics.comparison.none")
                    }
                }
                .lumenListRows()
            }
            .accessibilityIdentifier("native.analytics.comparison")
            .lumenPage()
            .navigationTitle(Text.shell("Week over week")).toolbarTitleDisplayMode(.inline)
        }

        private func week(_ period: FinancialDateRange, _ total: ExactQuantity, estimated: Bool) -> some View {
            LabeledContent {
                OverviewAmount(money: OverviewPresentation.money(total), estimated: estimated)
            } label: {
                Text(verbatim: OverviewPresentation.period(period, locale: locale))
            }
        }

        private func contribution(_ row: NativeAnalyticsContribution) -> some View {
            let localizer = Localizer(locale: locale)
            let figures = [row.first, row.second].compactMap(OverviewPresentation.money).map {
                NativeAnalyticsText.amount($0, estimated: row.isEstimated, locale: locale)
            }
            return LabeledContent {
                OverviewAmount(money: OverviewPresentation.money(row.change), signed: true, estimated: row.isEstimated)
            } label: {
                Text(verbatim: row.name ?? localizer("Uncategorized"))
                Text(verbatim: figures.joined(separator: " → "))
                    .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
            }
        }
    }
#endif
