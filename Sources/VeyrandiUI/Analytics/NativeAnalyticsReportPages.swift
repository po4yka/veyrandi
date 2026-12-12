#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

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
                    if let report = filtered ? analytics.categoriesReport : analytics.report,
                        let category = report.categories.first(where: { $0.categoryID?.rawValue == id })
                    {
                        NativeOverviewSourceRecords(
                            eventIDs: Set(category.eventIDs), title: "Category",
                            category: OverviewRouteResolution.selector(for: category, scope: .month),
                            report: report, reportCategory: category)
                    } else {
                        NativeOverviewRouteUnavailable()
                    }
                case let .periodRecords(start, end):
                    records(
                        analytics.report?.rows.first { $0.period.start == start && $0.period.end == end }?.events,
                        title: "Operations")
                case .purchasePatterns:
                    if let purchases, purchases.loaded {
                        NativePurchasePatternsPage(session: purchases)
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
                NativeOverviewSourceRecords(eventIDs: Set(events), title: title)
            } else {
                NativeOverviewRouteUnavailable()
            }
        }
    }

    struct NativeAnalyticsReportNotice: View {
        let report: NativeAnalyticsReport
        var category: NativeOverviewCategory?
        var showsShares = false
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @State private var addingRate = false

        private var missingRates: DifferenceTotals.MissingRates? {
            guard let category else { return NativeDifferenceProjection.missingRates(report.missingRateRows) }
            return NativeDifferenceProjection.missingRates(
                report.missingRateRows.filter { ($0.expense || $0.refund) && $0.category?.id == category.categoryID })
        }

        var body: some View {
            if !hidden {
                if let missingRates {
                    VStack(alignment: .leading, spacing: 8) {
                        let sentence = DifferenceSentence.incomplete(missingRates)
                        Text(verbatim: sentence.string(Localizer(locale: locale)))
                            .font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("native.analytics.missingRates")
                        Button {
                            addingRate = true
                        } label: {
                            Text.shell("Add rate")
                        }
                        .buttonStyle(.actionCapsule).accessibilityIdentifier("native.analytics.addRate")
                        .nativeWriteControl()
                    }
                    .sheet(isPresented: $addingRate) {
                        NativeOverviewCurrencySheet(addRate: true, sources: missingRates.currencyCodes)
                    }
                }
                if category == nil, report.hasUndatedRecords {
                    caption("Some records have no date.")
                }
                if let category {
                    if category.complete && category.amount.value.isNegative {
                        caption("A category has more refunds than spending.")
                    }
                } else if showsShares {
                    if report.categories.contains(where: { $0.complete && $0.amount.value.isNegative }) {
                        caption("A category has more refunds than spending.")
                    } else if report.categories.count > 1, report.categories.allSatisfy(\.complete),
                        report.categories.contains(where: { $0.compactPercent == nil })
                    {
                        caption("Category shares are unavailable.")
                    }
                }
            }
        }

        private func caption(_ key: LocalizedStringKey) -> some View {
            Text.shell(key).font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("native.analytics.spectrum.caption")
        }
    }

    struct NativeAnalyticsCashFlowPage: View {
        let session: NativeAnalyticsSession
        @Environment(\.locale) private var locale
        @Figures private var figures
        @State private var motion = NativeOverviewChartMotion()

        var body: some View {
            LumenList {
                if let report = session.report {
                    Section {
                        Text(verbatim: OverviewPresentation.period(report.covered, locale: locale))
                            .font(.subheadline).foregroundStyle(OverviewColors.secondaryLabel)
                        NativeAnalyticsReportNotice(report: report)
                        if report.holdsImported { NativeImportedHistoryLine() }
                        let block = NativeAnalyticsHours.of(report, figures.basis)?.texts(
                            figures, money: (report.income, report.expense, report.difference),
                            estimated: report.estimate)
                        figure("Income", report.income, estimated: report.estimate.income, time: block?[0])
                        figure("Expense", report.expense, estimated: report.estimate.expense, time: block?[1])
                        figure(
                            "Difference", report.difference, estimated: report.estimate.difference, signed: true,
                            time: block?[2])
                    }
                    if let snapshot = session.snapshots.snapshot {
                        Section {
                            NativeOverviewCashFlow(snapshot: snapshot, lead: false, showSummary: false, motion: motion)
                                .environment(\.marksImportedHistory, true)
                                .listRowInsets(.init()).listRowBackground(Color.clear)
                        } header: {
                            Text(verbatim: OverviewPresentation.period(snapshot.query.period, locale: locale))
                                .foregroundStyle(Lumen.secondaryInk)
                        }
                    }
                    periods(report)
                } else if session.failed {
                    Text.shell("The report could not be calculated. Check its source and period.").lumenOpenRows()
                } else {
                    ProgressView()
                }
            }
            .accessibilityIdentifier("native.analytics.cashFlow")
            .navigationTitle(Text.shell("Cash flow")).toolbarTitleDisplayMode(.inline)
        }

        private func periods(_ report: NativeAnalyticsReport) -> some View {
            Section {
                ForEach(report.rows, id: \.period) { row in
                    NavigationLink(
                        value: ShellRoute.analytics(.periodRecords(start: row.period.start, end: row.period.end))
                    ) {
                        periodRow(
                            row,
                            time: NativeAnalyticsHours.of(report, period: row.period, figures.basis)?.texts(
                                figures, money: (row.income, row.expense, row.difference), estimated: row.estimate))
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
            _ title: LocalizedStringKey, _ value: ExactQuantity?, estimated: Bool, signed: Bool = false,
            time: (shown: String, spoken: String)?
        ) -> some View {
            LabeledContent {
                OverviewAmount(
                    money: OverviewPresentation.money(value), signed: signed, estimated: estimated,
                    time: time)
            } label: {
                Text.shell(title)
            }
        }

        private func periodRow(_ row: NativeAnalyticsPeriodRow, time: [(shown: String, spoken: String)]?) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                LabeledContent {
                    OverviewAmount(
                        money: OverviewPresentation.money(row.difference), signed: true,
                        estimated: row.estimate.difference,
                        time: time?[2])
                } label: {
                    Text(verbatim: OverviewPresentation.period(row.period, locale: locale))
                }
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) {
                        Text.shell("Expense")
                        OverviewAmount(
                            money: OverviewPresentation.money(row.expense), estimated: row.estimate.expense,
                            time: time?[1])
                        Text.shell("Income")
                        OverviewAmount(
                            money: OverviewPresentation.money(row.income), estimated: row.estimate.income,
                            time: time?[0])
                    }
                    .fixedSize()
                    VStack(alignment: .leading, spacing: 4) {
                        figure("Expense", row.expense, estimated: row.estimate.expense, time: time?[1])
                        figure("Income", row.income, estimated: row.estimate.income, time: time?[0])
                    }
                }
                .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
            }
        }
    }

    struct NativeAnalyticsComparisonPage: View {
        let comparison: NativeAnalyticsWeekComparison?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Figures private var figures

        var body: some View {
            LumenList {
                if let comparison, !hidden {
                    let hours = NativeAnalyticsWeekHours.of(comparison, figures)
                    let totals = hours?.totals(figures)
                    let totalTexts = hours?.totalTexts(figures)
                    Section {
                        let sentence = NativeAnalyticsText.sentence(comparison, change: totals?[2], locale: locale)
                        Text(verbatim: sentence.shown).accessibilityLabel(Text(verbatim: sentence.spoken))
                        if comparison.holdsImported { NativeImportedHistoryLine() }
                        week(
                            comparison.first, comparison.firstTotal, estimated: comparison.estimates.previous,
                            time: totalTexts?[0])
                        week(
                            comparison.second, comparison.secondTotal, estimated: comparison.estimates.current,
                            time: totalTexts?[1])
                        Text.shell("Net expense of two complete weeks, by financial date.")
                            .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                    }
                    Section {
                        ForEach(comparison.contributions, id: \.self) { row in
                            NavigationLink(
                                value: ShellRoute.analytics(.comparisonCategory(categoryID: row.categoryID?.rawValue))
                            ) {
                                contribution(row, time: hours?.contribution(row, figures))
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
            .accessibilityIdentifier("native.analytics.comparison")
            .navigationTitle(Text.shell("Week over week")).toolbarTitleDisplayMode(.inline)
        }

        private func week(
            _ period: FinancialDateRange, _ total: ExactQuantity, estimated: Bool,
            time: (shown: String, spoken: String)?
        ) -> some View {
            LabeledContent {
                OverviewAmount(money: OverviewPresentation.money(total), estimated: estimated, time: time)
            } label: {
                Text(verbatim: OverviewPresentation.period(period, locale: locale))
            }
        }

        private func contribution(
            _ row: NativeAnalyticsContribution, time: [(shown: String, spoken: String)]?
        ) -> some View {
            let localizer = Localizer(locale: locale)
            let amounts = [(row.first, row.estimates.previous), (row.second, row.estimates.current)]
            let money: [(shown: String, spoken: String)] = amounts.compactMap { quantity, estimated in
                guard let value = OverviewPresentation.money(quantity) else { return nil }
                return (
                    NativeAnalyticsText.amount(value, estimated: estimated, locale: locale),
                    OverviewPresentation.spoken(value, estimated: estimated, locale: locale)
                )
            }
            let values = time.map { Array($0.prefix(2)) } ?? money
            let shown = values.map(\.shown)
            let spoken = values.map(\.spoken)
            return LabeledContent {
                OverviewAmount(
                    money: OverviewPresentation.money(row.change), signed: true, estimated: row.estimates.change,
                    time: time?[2])
            } label: {
                Text(verbatim: row.name ?? localizer("Uncategorized"))
                Text(verbatim: shown.joined(separator: " → "))
                    .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                    .accessibilityLabel(Text(verbatim: spoken.joined(separator: " → ")))
            }
        }
    }
#endif
