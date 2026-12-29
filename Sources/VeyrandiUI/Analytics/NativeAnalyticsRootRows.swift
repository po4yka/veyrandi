#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeAnalyticsWeekCard: View {
        let comparison: NativeAnalyticsWeekComparison
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Figures private var figures

        var body: some View {
            let hours = NativeAnalyticsWeekHours.of(comparison, figures)
            Section {
                NavigationLink(value: ShellRoute.analytics(.weekOverWeek)) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text.shell("Week over week").font(Font.allo(.body, weight: .medium))
                        if hidden {
                            Text.shell("Amounts are hidden")
                        } else {
                            let sentence = NativeAnalyticsText.sentence(
                                comparison, change: hours?.change, locale: locale)
                            Text(verbatim: sentence.shown).accessibilityLabel(Text(verbatim: sentence.spoken))
                            if let largest = (hours?.contributions ?? comparison.contributions).first,
                                let money = OverviewPresentation.money(largest.change)
                            {
                                let name = largest.name ?? Localizer(locale: locale)("No category")
                                let amount = NativeAnalyticsText.amount(
                                    money, estimated: largest.estimates.change, signed: true, locale: locale)
                                let time = hours?.contribution(largest)?[2].text
                                let change =
                                    time ?? (
                                        shown: amount,
                                        spoken: OverviewPresentation.spoken(
                                            money, estimated: largest.estimates.change, locale: locale, signed: true)
                                    )
                                Text(verbatim: "\(name) \(change.shown)")
                                    .font(Font.allo(.subheadline)).foregroundStyle(OverviewColors.secondaryLabel)
                                    .accessibilityLabel(Text(verbatim: "\(name) \(change.spoken)"))
                            }
                        }
                    }
                }
                .accessibilityIdentifier("native.analytics.weekOverWeek")
            }
        }
    }

    struct NativeAnalyticsInsights: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Figures private var figures

        private var today: FinancialDate? { NativeFinancialDay.from(referenceDate ?? shell.now) }

        private var yearly: NativeSubscriptionPlan? {
            guard let read = ledger.financialRead, let reporting = currency?.value?.reportingCurrency, let today
            else { return nil }
            return NativeSubscriptionPlan.ifAvailable(
                plans: read.ledger.planning.subscriptions, today: today, reportingCurrency: reporting)
        }

        var body: some View {
            Section {
                NativeOverviewInsightSection(inAnalytics: true)
                if let plan = yearly, plan.hasPlottedCharges || !plan.otherCurrency.isEmpty || !plan.isComplete {
                    subscriptions(plan, total: plan.isComplete && plan.otherCurrency.isEmpty ? plan.total : nil)
                }
            } header: {
                Text.shell("Insights").foregroundStyle(Lumen.secondaryInk)
            }
        }

        private func subscriptions(_ plan: NativeSubscriptionPlan, total: Money?) -> some View {
            NavigationLink(
                value: ShellRoute.subscriptionCosts(root: .analytics, spaceID: ledger.spaceID.rawValue)
            ) {
                LabeledContent {
                    if let total {
                        OverviewAmount(money: total, time: figures.text(total, on: today, as: .cost, estimated: false))
                    } else {
                        Text.shell(plan.isComplete ? "Other currencies" : "Incomplete")
                            .foregroundStyle(OverviewColors.secondaryLabel)
                    }
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text.shell("Subscriptions a year")
                        NativeInsightNewMark(.subscriptions, spaceID: ledger.spaceID.rawValue)
                    }
                    Text.shell("Next 12 months").font(Font.allo(.footnote)).foregroundStyle(
                        OverviewColors.secondaryLabel)
                }
            }
            .accessibilityIdentifier("native.analytics.subscriptions")
        }
    }

    struct NativeAnalyticsReportRows: View {
        let report: NativeAnalyticsReport?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Figures private var figures

        private func difference(_ hours: NativeAnalyticsHours?) -> String? {
            guard let report else { return nil }
            if hidden { return Localizer(locale: locale)("Amounts are hidden") }
            if let time = hours?.texts(
                figures, money: (report.income, report.expense, report.difference), estimated: report.estimate)?[2]
            {
                return time.shown
            }
            guard let money = OverviewPresentation.money(report.difference) else { return nil }
            return NativeAnalyticsText.amount(
                money, estimated: report.estimate.difference, signed: true, locale: locale)
        }

        private func workDays(_ hours: NativeAnalyticsHours?) -> (shown: String, spoken: String)? {
            guard figures.showsTime, let report, let hours else { return nil }
            return WorkDays.spent(hours, report, figures)?.text
        }

        private func leader(_ hours: NativeAnalyticsHours?) -> String? {
            if hidden, report != nil { return Localizer(locale: locale)("Amounts are hidden") }
            guard let report, report.expense != nil, report.categories.count > 1,
                let first = report.categories.first, first.complete,
                let money = OverviewPresentation.money(first.amount)
            else { return nil }
            let text = Localizer(locale: locale)
            if let hours,
                let top = figures.ranked(
                    report.categories, hours: report.categories.map { $0.hours(in: hours.categories, among: []) }
                )?.first
            {
                return "\(top.category.name ?? text("No category")) \(top.time.shown)"
            }
            let name = first.name ?? text("No category")
            return "\(name) \(NativeAnalyticsText.amount(money, estimated: first.isEstimated, locale: locale))"
        }

        var body: some View {
            let hours = report.flatMap { NativeAnalyticsHours.of($0, figures) }
            let workDays = workDays(hours)
            row("Cash flow", detail: difference(hours), route: .cashFlow, id: "cashFlow")
            row("Categories", detail: leader(hours), route: .categories, id: "categories")
            row("Work days", detail: workDays?.shown, spoken: workDays?.spoken, route: .workDays, id: "workDays")
        }

        private func row(
            _ title: LocalizedStringKey, detail: String?, spoken: String? = nil, route: AnalyticsRoute, id: String
        ) -> some View {
            NavigationLink(value: ShellRoute.analytics(route)) {
                let caption = detail.map { Text(verbatim: $0).accessibilityLabel(Text(verbatim: spoken ?? $0)) }
                NativeReportRow(title: Text.shell(title), detail: caption) { mark(id) }
            }
            .accessibilityIdentifier("native.analytics.report.\(id)")
        }

        @ViewBuilder private func mark(_ id: String) -> some View {
            if !hidden, let report {
                if id == "cashFlow", let income = OverviewChartGeometry.value(report.income),
                    let expense = OverviewChartGeometry.value(report.expense), max(income, expense) > 0
                {
                    NativeReportFlowMark(income: income, expense: max(0, expense))
                } else if id == "categories", report.expense != nil, report.categories.count > 1 {
                    let parts = shares(report.categories)
                    if !parts.isEmpty { LumenTileShareBar(parts: parts).frame(width: 64, height: 12) }
                }
            }
        }

        private func shares(_ categories: [NativeOverviewCategory]) -> [LumenTileShare] {
            let values = categories.compactMap { OverviewChartGeometry.value($0.amount) }
            let whole = values.reduce(0, +)
            guard values.count == categories.count, whole > 0, values.allSatisfy({ $0 >= 0 }) else { return [] }
            let parts = zip(categories, values).prefix(4).enumerated().map { index, part in
                LumenTileShare(
                    id: "\(index)", share: part.1 / whole, color: OverviewColors.category(part.0))
            }
            let rest = 1 - parts.map(\.share).reduce(0, +)
            guard categories.count > parts.count else { return parts }
            return parts + [LumenTileShare(id: "rest", share: rest, color: Lumen.secondaryInk)]
        }
    }

    struct NativeAnalyticsPurchaseRows: View {
        @Environment(\.nativePurchases) private var purchases
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeCurrencySession) private var currency

        private var due: Int? {
            guard let purchases, purchases.loaded, let book = ledger.book,
                let today = ledger.financialDay(referenceDate)
            else { return nil }
            let due = NativePurchaseReviews.dueIfAvailable(
                ledger: book, book: purchases.book, reportingCurrency: currency?.value?.reportingCurrency,
                rates: currency?.value?.activeRates ?? [], today: today)
            return due?.count
        }

        var body: some View {
            if let due {
                Section {
                    NavigationLink(
                        value: ShellRoute.purchaseDecisions(root: .analytics, spaceID: ledger.spaceID.rawValue)
                    ) {
                        LabeledContent {
                            Text(due, format: .number).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            Text.shell("Reviews to answer")
                        }
                    }
                    .accessibilityIdentifier("native.analytics.reviews")
                    NavigationLink(value: ShellRoute.analytics(.purchasePatterns)) {
                        Text.shell("Purchase patterns")
                    }
                    .accessibilityIdentifier("native.analytics.patterns")
                } header: {
                    Text.shell("Purchase decisions").foregroundStyle(Lumen.secondaryInk)
                }
            }
        }
    }
#endif
