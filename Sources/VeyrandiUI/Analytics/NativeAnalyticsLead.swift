#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeAnalyticsLead: View {
        let session: NativeAnalyticsSession
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.amountsHidden) private var hidden
        @Environment(ShellState.self) private var shell
        @Figures private var figures

        private var today: FinancialDate? { NativeFinancialDay.from(referenceDate ?? shell.now) }
        private var scope: NativeAnalyticsScope? {
            session.scope(today: today, referenceDate: referenceDate, locale: locale)
        }

        var body: some View {
            Section {
                if let scope, let today {
                    rangePicker.accessibilityIdentifier("native.analytics.range")
                    figures(scope, today: today)
                }
            }
        }

        @ViewBuilder private var rangePicker: some View {
            let picker = Picker(selection: session.rangeSelection) {
                Text.shell("Week").tag(NativeAnalyticsRange.week)
                Text.shell("Month").tag(NativeAnalyticsRange.month)
                Text.shell("Year").tag(NativeAnalyticsRange.year)
            } label: {
                Text.shell("Period")
            }
            if textSize.isAccessibilitySize {
                picker.pickerStyle(.menu)
            } else {
                picker.pickerStyle(.segmented)
            }
        }

        @ViewBuilder private func figures(_ scope: NativeAnalyticsScope, today: FinancialDate) -> some View {
            if let lead = session.lead, lead.input.today == today,
                lead.input.read.basis == ledger.financialRead?.basis
            {
                let report = lead.report
                let published = lead.input
                let waiting = published.scope != scope || session.input == nil
                let block = NativeAnalyticsHours.of(report, figures)?
                    .spectrum(
                        report.categories, total: report.expense, estimated: report.estimate.expense, figures)
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell("Spent").font(Font.allo(.body, weight: .medium))
                    Text(
                        verbatim: NativeAnalyticsText.caption(
                            status: scope.status(today: today), covered: report.covered, locale: locale)
                    )
                    .font(Font.allo(.subheadline)).foregroundStyle(OverviewColors.secondaryLabel)
                    .accessibilityIdentifier("native.analytics.caption")
                    Group {
                        if report.expense == nil, !hidden {
                            Text.shell("Incomplete").font(Font.allo(.body, weight: .medium))
                        } else {
                            LumenMoneyText(
                                money: OverviewPresentation.money(report.expense),
                                currency: published.reportingCurrency,
                                size: .hero, estimated: report.estimate.expense, time: block?.total)
                        }
                    }
                    .accessibilityIdentifier("native.analytics.expense")
                    if lead.holdsImportedHistory, !published.includesImported {
                        Text.shell("Without imported history")
                            .font(Font.allo(.subheadline)).foregroundStyle(OverviewColors.secondaryLabel)
                            .accessibilityIdentifier("native.analytics.withoutImportedHistory")
                    }
                    if report.holdsImported { NativeImportedHistoryLine() }
                    NativeAnalyticsReportNotice(report: report, showsShares: true)
                    if report.categories.count > 1 {
                        NativeAnalyticsSpectrum(report: report, block: block).padding(.top, 12)
                    }
                }
                .lumenHeroHandOff()
                .lumenPending(waiting)
            } else {
                unavailable
            }
        }

        @ViewBuilder private var unavailable: some View {
            if session.failed {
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
                LumenWaitBlock(chart: 120).accessibilityIdentifier("native.analytics.loading")
            }
        }
    }

    struct NativeAnalyticsSpectrum: View {
        let report: NativeAnalyticsReport
        private var categories: [NativeOverviewCategory] { report.categories }
        var block: NativeAnalyticsTimeBlock?
        @Environment(ShellState.self) private var shell
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.nativeCategoryZoom) private var zoom

        var body: some View {
            let grouped = NativeOverviewProjection.chartCategoriesIfAvailable(categories)
            let groups = block?.groups ?? grouped ?? Array(categories.prefix(5))
            let state = LumenSpectrumShares.state(
                hidden: hidden,
                amounts: categories.map { $0.complete ? OverviewChartGeometry.number($0.amount.value) : nil },
                percents: report.expense != nil && grouped != nil && groups.allSatisfy { $0.compactPercent != nil })
            VStack(alignment: .leading, spacing: 8) {
                LumenSpectrum(parts: groups.map { part($0, state: state) }, state: state, zoom: zoom, open: open)
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("native.analytics.spectrum")
                if state == .hidden {
                    Text.shell("Amounts are hidden").font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                        .accessibilityIdentifier("native.analytics.spectrum.caption")
                }
            }
        }

        private func part(
            _ category: NativeOverviewCategory, state: LumenSpectrumState
        ) -> LumenSpectrumPart<NativeOverviewCategoryKey> {
            let money = category.complete ? OverviewPresentation.money(category.amount) : nil
            let amount: (shown: String, spoken: String)
            if let time = block?.parts[category.selectionKey] {
                amount = time
            } else if let money {
                let signed = state == .negative
                amount = (
                    NativeAnalyticsText.amount(money, estimated: category.isEstimated, signed: signed, locale: locale),
                    OverviewPresentation.spoken(money, estimated: category.isEstimated, locale: locale, signed: signed)
                )
            } else {
                let unavailable = Localizer(locale: locale)("Unavailable")
                amount = (unavailable, unavailable)
            }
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
        private let totals: [FigureTime]
        let contributions: [NativeAnalyticsContribution]
        private let rows: [NativeAnalyticsContribution: [FigureTime]]

        static func of(_ comparison: NativeAnalyticsWeekComparison, _ figures: FigureRenderer) -> Self? {
            guard
                let times = figures.block({ basis in
                    guard let first = basis.expense(comparison.firstLife),
                        let second = basis.expense(comparison.secondLife)
                    else { return nil }
                    return FigureBlock(entries: entries(comparison, first: first, second: second))
                })
            else { return nil }
            let rows = comparison.contributions.enumerated().map { index, row in
                (row, Array(times[(3 + index * 3)..<(6 + index * 3)]))
            }
            let order: [Int]
            do {
                order = try FigureRenderer.order(rows.map { $0.1[2] }, magnitude: true)
            } catch {
                NativeFailureLog.record("week contribution order", error)
                return nil
            }
            return .init(
                totals: Array(times.prefix(3)), contributions: order.map { rows[$0].0 },
                rows: Dictionary(rows) { first, _ in first })
        }

        private static func entries(
            _ comparison: NativeAnalyticsWeekComparison, first: NativeLifeTimeFlow, second: NativeLifeTimeFlow
        ) -> [FigureEntry] {
            let estimates = comparison.estimates
            var entries = [
                FigureEntry(
                    hours: first.expense, money: comparison.firstTotal.value, as: .level,
                    estimated: estimates.previous),
                FigureEntry(
                    hours: second.expense, money: comparison.secondTotal.value, as: .level,
                    estimated: estimates.current),
                FigureEntry(
                    hours: NativeLifeTime.difference(second.expense, first.expense), money: comparison.change.value,
                    as: .cost, estimated: estimates.change, phrase: true),
            ]
            for row in comparison.contributions {
                let before = first.categories[row.categoryID] ?? .zero
                let after = second.categories[row.categoryID] ?? .zero
                entries += [
                    FigureEntry(hours: before, money: row.first.value, as: .level, estimated: row.estimates.previous),
                    FigureEntry(hours: after, money: row.second.value, as: .level, estimated: row.estimates.current),
                    FigureEntry(
                        hours: NativeLifeTime.difference(after, before), money: row.change.value, as: .change,
                        estimated: row.estimates.change),
                ]
            }
            return entries
        }

        var previous: FigureTime { totals[0] }
        var current: FigureTime { totals[1] }
        var change: FigureTime { totals[2] }

        func contribution(_ row: NativeAnalyticsContribution) -> [FigureTime]? { rows[row] }
    }

    struct NativeAnalyticsRootPeriodRow: View {
        let session: NativeAnalyticsSession
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(ShellState.self) private var shell: ShellState?
        @Environment(\.dynamicTypeSize) private var textSize

        private var today: FinancialDate? { NativeFinancialDay.from(referenceDate ?? shell?.now ?? ledger.now()) }

        private var bounds: NativeAnalyticsBounds? {
            guard let read = ledger.financialRead, let today else { return nil }
            return NativeAnalyticsBounds.ifAvailable(read: read, today: today)
        }

        var body: some View {
            if let today, let scope = session.scope(today: today, referenceDate: referenceDate, locale: locale) {
                let options = menuScopes
                let scopes = options.contains(scope) ? options : [scope]
                let selection = scopes.firstIndex(of: scope) ?? 0
                let items = items(for: scopes)
                let names = items.map { $0.spokenLabel ?? $0.name }
                RootPeriodRow(
                    identifier: "native.analytics.period",
                    items: items,
                    selection: selection,
                    select: { session.select(anchor: scopes[$0].period.start) },
                    label: Text.shell("Period"), value: names[selection], subtitle: names[selection], inset: 0,
                    choices: {
                        Button {
                            session.select(anchor: today)
                        } label: {
                            Label {
                                Text.shell("Current period")
                            } icon: {
                                Image(systemName: "calendar")
                            }
                        }
                        .disabled(scope.period.start <= today && today <= scope.period.end)
                        if textSize.isAccessibilitySize {
                            ForEach(scopes.indices, id: \.self) { index in
                                let item = scopes[index]
                                Button {
                                    session.select(anchor: item.period.start)
                                } label: {
                                    Text(verbatim: names[index])
                                }
                                .disabled(item == scope)
                                .accessibilityIdentifier("native.analytics.period.\(index)")
                            }
                        }
                    })
            } else {
                Color.clear.frame(height: 0).preference(key: NativeRootPeriodName.self, value: "")
            }
        }

        private func items(for scopes: [NativeAnalyticsScope]) -> [RootPeriodItem] {
            let monthName = RootMonthRow.names(in: locale)
            let monthTitle = RootMonthRow.titles(in: locale)
            return scopes.enumerated().map { offset, scope in
                let full = NativeAnalyticsText.name(of: scope, month: monthTitle, locale: locale)
                guard scope.range == .month else {
                    return RootPeriodItem(id: offset, name: full, selectedCaption: "", spokenLabel: full)
                }
                let month = NativeStoryMonth(containing: scope.period.start)
                let year = RootMonthRow.year(month.year, in: locale)
                return RootPeriodItem(
                    id: offset, name: monthName(month), caption: month.month == 12 ? year : nil,
                    selectedCaption: year, spokenLabel: full)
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
