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
        @Figures private var figures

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
                let block = NativeAnalyticsHours.of(report, figures)?
                    .spectrum(
                        report.categories, total: report.expense, estimated: report.estimate.expense, figures)
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell("Expense").font(.subheadline).foregroundStyle(OverviewColors.secondaryLabel)
                    LumenMoneyText(
                        money: OverviewPresentation.money(report.expense), currency: currency?.value?.reportingCurrency,
                        size: .hero, estimated: report.estimate.expense,
                        time: block?.total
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
                    NativeAnalyticsSpectrum(categories: report.categories, block: block).padding(.top, 12)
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
        var block: NativeAnalyticsTimeBlock?
        @Environment(ShellState.self) private var shell
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        nonisolated static func groups(_ categories: [NativeOverviewCategory]) -> [NativeOverviewCategory] {
            NativeOverviewProjection.chartCategoriesIfAvailable(categories) ?? Array(categories.prefix(5))
        }

        private var grouped: [NativeOverviewCategory]? {
            NativeOverviewProjection.chartCategoriesIfAvailable(categories)
        }

        private var groups: [NativeOverviewCategory] {
            block?.groups ?? Self.groups(categories)
        }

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
            let time = block?.parts[category.selectionKey]?.shown
            let amount =
                time
                ?? money.map {
                    NativeAnalyticsText.amount(
                        $0, estimated: category.isEstimated, signed: state == .negative, locale: locale)
                } ?? Localizer(locale: locale)("Unavailable")
            return LumenSpectrumPart(
                key: category.selectionKey, name: category.displayName(locale), amount: amount,
                percent: state == .shares
                    ? OverviewPresentation.percentage(
                        block.map { $0.percents[category.selectionKey] } ?? category.compactPercent, locale: locale,
                        compact: true)
                    : nil,
                weight: block?.hours[category.selectionKey].flatMap(OverviewChartGeometry.number)
                    ?? OverviewChartGeometry.number(category.amount.value) ?? 0,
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

    struct NativeAnalyticsWeekHours {
        let totals: [FigureTime]
        private let rows: [NativeAnalyticsContribution: [FigureTime]]

        static func of(_ comparison: NativeAnalyticsWeekComparison, _ figures: FigureRenderer) -> Self? {
            guard
                let flows = figures.measure({ basis in
                    basis.expense(comparison.firstLife).flatMap { first in
                        basis.expense(comparison.secondLife).map { (first, $0) }
                    }
                })
            else { return nil }
            let (first, second) = flows
            let estimated = comparison.isEstimated
            var entries = [
                FigureEntry(hours: first.expense, money: comparison.firstTotal.value, as: .level, estimated: estimated),
                FigureEntry(
                    hours: second.expense, money: comparison.secondTotal.value, as: .level, estimated: estimated),
                FigureEntry(
                    hours: NativeLifeTime.difference(second.expense, first.expense), money: comparison.change.value,
                    as: .cost, estimated: estimated, phrase: true),
            ]
            for row in comparison.contributions {
                let before = first.categories[row.categoryID] ?? .zero
                let after = second.categories[row.categoryID] ?? .zero
                entries += [
                    FigureEntry(hours: before, money: row.first.value, as: .level, estimated: row.isEstimated),
                    FigureEntry(hours: after, money: row.second.value, as: .level, estimated: row.isEstimated),
                    FigureEntry(
                        hours: NativeLifeTime.difference(after, before), money: row.change.value, as: .change,
                        estimated: row.isEstimated),
                ]
            }
            guard let times = figures.times(entries) else { return nil }
            let rows = comparison.contributions.enumerated().map { index, row in
                (row, Array(times[(3 + index * 3)..<(6 + index * 3)]))
            }
            return .init(totals: Array(times.prefix(3)), rows: Dictionary(rows) { first, _ in first })
        }

        func contribution(_ row: NativeAnalyticsContribution) -> [FigureTime]? { rows[row] }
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

        static func sentence(
            _ comparison: NativeAnalyticsWeekComparison, change time: FigureTime?, locale: Locale
        ) -> (shown: String, spoken: String) {
            let localizer = Localizer(locale: locale)
            let first = OverviewPresentation.period(comparison.first, locale: locale)
            let second = OverviewPresentation.period(comparison.second, locale: locale)
            guard !comparison.change.value.isZero else {
                let text = localizer("Expense did not change from \(first) to \(second).")
                return (text, text)
            }
            let rose = comparison.change.value.isPositive
            let magnitude = comparison.change.negatedIfRepresentable
            let money =
                OverviewPresentation.money(rose ? comparison.change : magnitude)
                .map { localizer.money($0, signed: false) } ?? ""
            let text = { (amount: String) in
                rose
                    ? localizer("Expense rose \(amount) from \(first) to \(second).")
                    : localizer("Expense fell \(amount) from \(first) to \(second).")
            }
            if let time { return (text(time.shown), text(time.spoken)) }
            guard comparison.isEstimated else { return (text(money), text(money)) }
            return (text("≈\u{00A0}" + money), text(localizer("life.about \(money)")))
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
