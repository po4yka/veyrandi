#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeAnalyticsWeekCard: View {
        let comparison: NativeAnalyticsWeekComparison
        @Environment(ShellState.self) private var shell
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Figures private var figures

        var body: some View {
            let hours = NativeAnalyticsWeekHours.of(comparison, figures)
            Section {
                NavigationLink(value: ShellRoute.analytics(.weekOverWeek)) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text.shell("Week over week").font(.headline)
                        if hidden {
                            Text.shell("Amounts are hidden")
                        } else {
                            let sentence = NativeAnalyticsText.sentence(
                                comparison, change: hours?.totals(figures)?[2], locale: locale)
                            Text(verbatim: sentence.shown).accessibilityLabel(Text(verbatim: sentence.spoken))
                            if let largest = comparison.contributions.first,
                                let money = OverviewPresentation.money(largest.change)
                            {
                                let name = largest.name ?? Localizer(locale: locale)("Uncategorized")
                                let amount = NativeAnalyticsText.amount(
                                    money, estimated: largest.isEstimated, signed: true, locale: locale)
                                let time = hours?.contribution(largest, figures)?[2]
                                let change =
                                    time.map {
                                        NativeAnalyticsText.approximate(
                                            $0, estimated: largest.isEstimated, locale: locale)
                                    } ?? (shown: amount, spoken: amount)
                                Text(verbatim: "\(name) \(change.shown)")
                                    .font(.subheadline).foregroundStyle(OverviewColors.secondaryLabel)
                                    .accessibilityLabel(Text(verbatim: "\(name) \(change.spoken)"))
                            }
                        }
                    }
                }
                .accessibilityIdentifier("native.analytics.weekOverWeek")
                Button {
                    shell.askAbout(start: comparison.second.start)
                } label: {
                    Text.shell("Ask about this")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityHint(Text.shell("Week over week"))
                .accessibilityIdentifier("native.analytics.weekOverWeek.ask")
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
                NativeOverviewInsightSection(showsTitle: false, marksNew: true)
                NavigationLink(
                    value: ShellRoute.subscriptionCosts(root: .analytics, spaceID: ledger.spaceID.rawValue)
                ) {
                    LabeledContent {
                        let total = yearly.flatMap { $0.isComplete ? $0.total : nil }
                        OverviewAmount(
                            money: total,
                            time: total.flatMap { figures.text($0, on: today, as: .cost) })
                    } label: {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text.shell("Subscriptions a year")
                            NativeInsightNewMark(.subscriptions, spaceID: ledger.spaceID.rawValue)
                        }
                        Text.shell("Next 12 months").font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                    }
                }
                .accessibilityIdentifier("native.analytics.subscriptions")
                Button {
                    shell.askAbout(start: nil)
                } label: {
                    Text.shell("Ask about this")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityHint(Text.shell("Subscriptions a year"))
                .accessibilityIdentifier("native.analytics.subscriptions.ask")
            } header: {
                Text.shell("Insights").foregroundStyle(Lumen.secondaryInk)
            }
        }
    }

    struct NativeAnalyticsReportRows: View {
        let report: NativeAnalyticsReport?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Figures private var figures

        private var caption: String? {
            report.map { OverviewPresentation.period($0.covered, locale: locale) }
        }

        private var difference: String? {
            guard !hidden, let report else { return nil }
            if let time = NativeAnalyticsHours.of(report, figures.basis)?.texts(
                figures, money: (report.income, report.expense, report.difference))?[2]
            {
                let estimated = report.estimate.difference
                return NativeAnalyticsText.approximate(time, estimated: estimated, locale: locale).shown
            }
            guard let money = OverviewPresentation.money(report.difference) else { return nil }
            return NativeAnalyticsText.amount(
                money, estimated: report.estimate.difference, signed: true, locale: locale)
        }

        private var leader: String? {
            guard !hidden, let first = report?.categories.first, first.complete,
                let money = OverviewPresentation.money(first.amount)
            else { return nil }
            let name = first.name ?? Localizer(locale: locale)("Uncategorized")
            if let report, let hours = NativeAnalyticsHours.of(report, figures.basis),
                let spent = NativeLifeTime.follows(
                    first.isOther ? nil : hours.categories[first.categoryID], first.amount.value),
                let time = figures.text(NativeFigure(.hours(spent), as: .level))
            {
                let amount = NativeAnalyticsText.approximate(time, estimated: first.isEstimated, locale: locale)
                return "\(name) \(amount.shown)"
            }
            return "\(name) \(NativeAnalyticsText.amount(money, estimated: first.isEstimated, locale: locale))"
        }

        var body: some View {
            row("Cash flow", detail: [caption, difference], route: .cashFlow, id: "cashFlow")
            row("Categories", detail: [caption, leader], route: .categories, id: "categories")
        }

        private func row(
            _ title: LocalizedStringKey, detail: [String?], route: AnalyticsRoute, id: String
        ) -> some View {
            NavigationLink(value: ShellRoute.analytics(route)) {
                VStack(alignment: .leading, spacing: 2) {
                    Text.shell(title)
                    Text(verbatim: detail.compactMap { $0 }.joined(separator: " · "))
                        .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                }
            }
            .accessibilityIdentifier("native.analytics.report.\(id)")
        }
    }

    struct NativeAnalyticsPurchaseRows: View {
        @Environment(\.nativePurchases) private var purchases
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeCurrencySession) private var currency

        private var due: Int? {
            guard let purchases, purchases.loaded, let book = ledger.book,
                let today = NativeFinancialDay.from(referenceDate ?? Date())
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
                            Text(verbatim: "\(due)").monospacedDigit().foregroundStyle(Lumen.secondaryInk)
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
