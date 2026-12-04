#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeAnalyticsLead: View {
        let session: NativeAnalyticsSession
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(ShellState.self) private var shell

        private var today: FinancialDate? { NativeFinancialDay.from(referenceDate ?? shell.now) }
        private var scope: NativeAnalyticsScope? {
            session.scope(today: today, referenceDate: referenceDate, locale: locale)
        }

        var body: some View {
            Section {
                if let scope, let today {
                    Picker(selection: rangeBinding) {
                        Text.shell("Week").tag(NativeAnalyticsRange.week)
                        Text.shell("Month").tag(NativeAnalyticsRange.month)
                        Text.shell("Year").tag(NativeAnalyticsRange.year)
                    } label: {
                        Text.shell("Period")
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("native.analytics.range")
                    figures(scope, today: today)
                }
            }
        }

        private var rangeBinding: Binding<NativeAnalyticsRange> {
            Binding(get: { session.range }, set: { session.range = $0 })
        }

        @ViewBuilder private func figures(_ scope: NativeAnalyticsScope, today: FinancialDate) -> some View {
            if let report = session.report {
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell("Expense").font(.subheadline).foregroundStyle(OverviewColors.secondaryLabel)
                    LumenMoneyText(
                        money: OverviewPresentation.money(report.expense), currency: currency?.value?.reportingCurrency,
                        size: .hero, estimated: report.estimate.expense
                    )
                    .accessibilityIdentifier("native.analytics.expense")
                    Text(
                        verbatim: NativeAnalyticsText.caption(
                            status: scope.status(today: today), covered: report.covered, locale: locale)
                    )
                    .font(.subheadline).foregroundStyle(OverviewColors.secondaryLabel)
                    .accessibilityIdentifier("native.analytics.caption")
                    if session.holdsImportedHistory, session.input?.includesImported == false {
                        Text.shell("Without imported history")
                            .font(.subheadline).foregroundStyle(OverviewColors.secondaryLabel)
                            .accessibilityIdentifier("native.analytics.withoutImportedHistory")
                    }
                    if report.holdsImported { NativeImportedHistoryLine() }
                    NativeAnalyticsSpectrum(categories: report.categories).padding(.top, 12)
                }
            } else if session.failed {
                Text.shell("The report could not be calculated. Check its source and period.")
            } else if currency?.value?.reportingCurrency == nil {
                Text.shell("Choose a reporting currency and a valid report period.")
                Button {
                    shell.present(.settings, from: "native.report.currencySettings")
                } label: {
                    Text.shell("Currency and rates")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.report.currencySettings")
            } else if ledger.financialRead != nil {
                ProgressView().accessibilityIdentifier("native.analytics.loading")
            }
        }
    }

    struct NativeAnalyticsSpectrum: View {
        let categories: [NativeOverviewCategory]
        @Environment(ShellState.self) private var shell
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        private var grouped: [NativeOverviewCategory]? {
            NativeOverviewProjection.chartCategoriesIfAvailable(categories)
        }

        private var groups: [NativeOverviewCategory] { grouped ?? Array(categories.prefix(5)) }

        private var state: LumenSpectrumState {
            let groups = groups
            return LumenSpectrumShares.state(
                hidden: hidden,
                amounts: groups.map { $0.complete ? OverviewChartGeometry.number($0.amount.value) : nil },
                percents: grouped != nil && groups.allSatisfy { $0.compactPercent != nil })
        }

        var body: some View {
            let state = state
            VStack(alignment: .leading, spacing: 8) {
                LumenSpectrum(parts: groups.map { part($0, state: state) }, state: state, open: open)
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("native.analytics.spectrum")
                switch state {
                case .hidden: caption("Amounts are hidden")
                case .incomplete: caption("Incomplete")
                case .negative: caption("A category has more refunds than spending.")
                case .shares, .empty: EmptyView()
                }
            }
        }

        private func caption(_ key: LocalizedStringKey) -> some View {
            Text.shell(key).font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                .accessibilityIdentifier("native.analytics.spectrum.caption")
        }

        private func part(
            _ category: NativeOverviewCategory, state: LumenSpectrumState
        ) -> LumenSpectrumPart<NativeOverviewCategoryKey> {
            let money = category.complete ? OverviewPresentation.money(category.amount) : nil
            let amount =
                money.map {
                    NativeAnalyticsText.amount(
                        $0, estimated: category.isEstimated, signed: state == .negative, locale: locale)
                } ?? Localizer(locale: locale)("Unavailable")
            return LumenSpectrumPart(
                key: category.selectionKey, name: category.displayName(locale), amount: amount,
                percent: state == .shares
                    ? OverviewPresentation.percentage(category.compactPercent, locale: locale, compact: true) : nil,
                weight: OverviewChartGeometry.number(category.amount.value) ?? 0,
                color: OverviewColors.category(category))
        }

        private func open(_ key: NativeOverviewCategoryKey) {
            switch key {
            case .category(let id):
                shell.open(.analytics(.categoryRecords(categoryID: id.rawValue, filtered: false)))
            case .uncategorized: shell.open(.analytics(.categoryRecords(categoryID: nil, filtered: false)))
            case .other: shell.open(.analytics(.categories))
            }
        }
    }

    enum NativeAnalyticsText {
        static func name(of scope: NativeAnalyticsScope, locale: Locale) -> String {
            guard let first = NativeFinancialDay.display(scope.period.start) else { return "" }
            switch scope.range {
            case .week: return OverviewPresentation.period(scope.period, locale: locale)
            case .month: return first.formatted(Date.FormatStyle(locale: locale).year().month(.abbreviated))
            case .year: return first.formatted(Date.FormatStyle(locale: locale).year())
            }
        }

        static func caption(
            status: NativeAnalyticsStatus, covered: FinancialDateRange, locale: Locale
        ) -> String {
            let localizer = Localizer(locale: locale)
            let dates = OverviewPresentation.period(covered, locale: locale)
            switch status {
            case .inProgress:
                let status = localizer("in progress")
                return status.prefix(1).localizedUppercase + status.dropFirst() + " · " + dates
            case .ended: return dates
            case .upcoming: return localizer("Upcoming") + " · " + dates
            }
        }

        static func amount(_ money: Money, estimated: Bool, signed: Bool = false, locale: Locale) -> String {
            (estimated ? "≈\u{00A0}" : "") + Localizer(locale: locale).money(money, signed: signed)
        }

        static func sentence(_ comparison: NativeAnalyticsWeekComparison, locale: Locale) -> String {
            let localizer = Localizer(locale: locale)
            let first = OverviewPresentation.period(comparison.first, locale: locale)
            let second = OverviewPresentation.period(comparison.second, locale: locale)
            guard !comparison.change.value.isZero else {
                return localizer("Expense did not change from \(first) to \(second).")
            }
            let rose = comparison.change.value.isPositive
            let magnitude = comparison.change.negatedIfRepresentable
            let money = OverviewPresentation.money(rose ? comparison.change : magnitude)
            let amount =
                (comparison.isEstimated ? "≈\u{00A0}" : "") + (money.map { localizer.money($0, signed: false) } ?? "")
            return rose
                ? localizer("Expense rose \(amount) from \(first) to \(second).")
                : localizer("Expense fell \(amount) from \(first) to \(second).")
        }
    }

    struct NativeAnalyticsRootPeriodRow: View {
        let session: NativeAnalyticsSession
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(ShellState.self) private var shell: ShellState?

        private var today: FinancialDate? { NativeFinancialDay.from(referenceDate ?? shell?.now ?? Date()) }

        private var bounds: NativeAnalyticsBounds? {
            guard let read = ledger.financialRead, let today else { return nil }
            return NativeAnalyticsBounds.ifAvailable(read: read, today: today)
        }

        var body: some View {
            if let today, let scope = session.scope(today: today, referenceDate: referenceDate, locale: locale) {
                let scopes = menuScopes.contains(scope) ? menuScopes : [scope]
                let name = NativeAnalyticsText.name(of: scope, locale: locale)
                RootPeriodRow(
                    identifier: "native.analytics.period",
                    items: scopes.enumerated().map { offset, item in
                        RootPeriodItem(id: offset, name: NativeAnalyticsText.name(of: item, locale: locale))
                    },
                    selection: scopes.firstIndex(of: scope) ?? 0,
                    select: { session.anchor = scopes[$0].period.start },
                    label: Text.shell("Period"), value: name, subtitle: name, inset: 0,
                    choices: {
                        Button {
                            session.anchor = today
                        } label: {
                            Label {
                                Text.shell("Current period")
                            } icon: {
                                Image(systemName: "calendar")
                            }
                        }
                        .disabled(scope.period.start <= today && today <= scope.period.end)
                    })
            } else {
                Color.clear.frame(height: 0).preference(key: NativeRootPeriodName.self, value: "")
            }
        }

        private var menuScopes: [NativeAnalyticsScope] {
            let firstWeekday = NativeAnalyticsSession.firstWeekday(referenceDate: referenceDate, locale: locale)
            return bounds?.scopesIfAvailable(range: session.range, firstWeekday: firstWeekday) ?? []
        }
    }

    extension NativeAnalyticsSession {
        nonisolated static func firstWeekday(referenceDate: Date?, locale: Locale) -> Int {
            referenceDate == nil ? (NativeCalendarWeekStart.firstWeekday(locale) + 5) % 7 + 1 : 1
        }

        func scope(today: FinancialDate?, referenceDate: Date?, locale: Locale) -> NativeAnalyticsScope? {
            guard let today else { return nil }
            return NativeAnalyticsScope.ifValid(
                range: range, containing: anchor ?? today,
                firstWeekday: Self.firstWeekday(referenceDate: referenceDate, locale: locale)
            )
        }
    }
#endif
