#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The one entry to the comparison. It leads with one sentence and the largest category change.
    struct NativeAnalyticsWeekCard: View {
        let comparison: NativeAnalyticsWeekComparison
        @Environment(ShellState.self) private var shell
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            Section {
                NavigationLink(value: ShellRoute.analytics(.weekOverWeek)) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text.shell("Week over week").font(.headline)
                        if hidden {
                            Text.shell("Amounts are hidden")
                        } else {
                            Text(verbatim: NativeAnalyticsText.sentence(comparison, locale: locale))
                            if let largest = comparison.contributions.first,
                                let money = OverviewPresentation.money(largest.change)
                            {
                                let name = largest.name ?? Localizer(locale: locale)("Uncategorized")
                                let change = NativeAnalyticsText.amount(
                                    money, estimated: largest.isEstimated, signed: true, locale: locale)
                                Text(verbatim: "\(name) \(change)")
                                    .font(.subheadline).foregroundStyle(OverviewColors.secondaryLabel)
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

    /// The fact card and the fact rows. Each row opens the page that names its basis and limit.
    struct NativeAnalyticsInsights: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate

        private var yearly: NativeSubscriptionPlan? {
            guard let read = ledger.financialRead, let reporting = currency?.value?.reportingCurrency,
                let today = NativeFinancialDay.from(referenceDate ?? shell.now)
            else { return nil }
            return try? .make(plans: read.ledger.planning.subscriptions, today: today, reportingCurrency: reporting)
        }

        var body: some View {
            Section {
                NativeOverviewInsightSection(showsTitle: false, marksNew: true)
                NavigationLink(
                    value: ShellRoute.subscriptionCosts(root: .analytics, spaceID: ledger.spaceID.rawValue)
                ) {
                    LabeledContent {
                        OverviewAmount(money: yearly.flatMap { $0.isComplete ? $0.total : nil })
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

    /// The Cash flow and Categories rows. A row names the scope and its leading fact.
    struct NativeAnalyticsReportRows: View {
        let report: NativeAnalyticsReport?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        private var caption: String? {
            report.map { OverviewPresentation.period($0.covered, locale: locale) }
        }

        private var difference: String? {
            guard !hidden, let report, let money = OverviewPresentation.money(report.difference) else { return nil }
            return NativeAnalyticsText.amount(
                money, estimated: report.estimate.difference, signed: true, locale: locale)
        }

        private var leader: String? {
            guard !hidden, let first = report?.categories.first, first.complete,
                let money = OverviewPresentation.money(first.amount)
            else { return nil }
            let name = first.name ?? Localizer(locale: locale)("Uncategorized")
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

    /// Reviews to answer and Purchase patterns read the book of the open space, in every space.
    struct NativeAnalyticsPurchaseRows: View {
        @Environment(\.nativePurchases) private var purchases
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeCurrencySession) private var currency

        private var due: Int? {
            guard let purchases, purchases.loaded, let book = ledger.book,
                let today = NativeFinancialDay.from(referenceDate ?? Date())
            else { return nil }
            let due = try? NativePurchaseReviews.due(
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
                            Text(verbatim: "\(due)").monospacedDigit()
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
