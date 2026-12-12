#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeAnalyticsLead: View {
        @Bindable var session: NativeAnalyticsSession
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
            let picker = Picker(selection: $session.range) {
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
            if let report = session.report, let published = session.input, published.scope == scope,
                published.today == today
            {
                let block = NativeAnalyticsHours.of(report, figures.basis)?
                    .spectrum(
                        report.categories, total: report.expense, estimated: report.estimate.expense, figures)
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell("Expense").font(.body.weight(.medium))
                    Text(
                        verbatim: NativeAnalyticsText.caption(
                            status: scope.status(today: today), covered: report.covered, locale: locale)
                    )
                    .font(.subheadline).foregroundStyle(OverviewColors.secondaryLabel)
                    .accessibilityIdentifier("native.analytics.caption")
                    Group {
                        if report.expense == nil, !hidden {
                            Text.shell("Incomplete").font(.body.weight(.medium))
                        } else {
                            LumenMoneyText(
                                money: OverviewPresentation.money(report.expense),
                                currency: published.reportingCurrency,
                                size: .hero, estimated: report.estimate.expense, time: block?.total)
                        }
                    }
                    .accessibilityIdentifier("native.analytics.expense")
                    if session.holdsImportedHistory, !published.includesImported {
                        Text.shell("Without imported history")
                            .font(.subheadline).foregroundStyle(OverviewColors.secondaryLabel)
                            .accessibilityIdentifier("native.analytics.withoutImportedHistory")
                    }
                    if report.holdsImported { NativeImportedHistoryLine() }
                    NativeAnalyticsReportNotice(report: report, showsShares: true)
                    if report.categories.count > 1 {
                        NativeAnalyticsSpectrum(report: report, block: block).padding(.top, 12)
                    }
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
        let report: NativeAnalyticsReport
        private var categories: [NativeOverviewCategory] { report.categories }
        var block: NativeAnalyticsTimeBlock?
        @Environment(ShellState.self) private var shell
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        private func ordered(_ groups: [NativeOverviewCategory]) -> [NativeOverviewCategory] {
            guard let order = block?.order, order.count == groups.count else { return groups }
            return order.compactMap { key in groups.first { $0.selectionKey == key } }
        }

        var body: some View {
            let grouped = NativeOverviewProjection.chartCategoriesIfAvailable(categories)
            let groups = ordered(grouped ?? Array(categories.prefix(5)))
            let state = LumenSpectrumShares.state(
                hidden: hidden,
                amounts: categories.map { $0.complete ? OverviewChartGeometry.number($0.amount.value) : nil },
                percents: report.expense != nil && grouped != nil && groups.allSatisfy { $0.compactPercent != nil })
            VStack(alignment: .leading, spacing: 8) {
                LumenSpectrum(parts: groups.map { part($0, state: state) }, state: state, open: open)
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("native.analytics.spectrum")
                if state == .hidden {
                    Text.shell("Amounts are hidden").font(.subheadline).foregroundStyle(Lumen.secondaryInk)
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
        let comparison: NativeAnalyticsWeekComparison
        let first: NativeLifeTimeFlow
        let second: NativeLifeTimeFlow

        static func of(_ comparison: NativeAnalyticsWeekComparison, _ figures: FigureRenderer) -> Self? {
            guard let first = figures.basis?.expense(comparison.firstLife),
                let second = figures.basis?.expense(comparison.secondLife)
            else { return nil }
            return .init(comparison: comparison, first: first, second: second)
        }

        private var totalEntries: [FigureEntry] {
            [
                FigureEntry(
                    hours: first.expense, money: comparison.firstTotal.value, as: .level,
                    estimated: comparison.estimates.previous),
                FigureEntry(
                    hours: second.expense, money: comparison.secondTotal.value, as: .level,
                    estimated: comparison.estimates.current),
                FigureEntry(
                    hours: NativeLifeTime.difference(second.expense, first.expense), money: comparison.change.value,
                    as: .cost, estimated: comparison.estimates.change),
            ]
        }

        func totals(_ figures: FigureRenderer) -> [NativeLifeTimeValue]? {
            figures.values(totalEntries)
        }

        func totalTexts(_ figures: FigureRenderer) -> [(shown: String, spoken: String)]? {
            figures.texts(totalEntries)
        }

        func contribution(
            _ row: NativeAnalyticsContribution, _ figures: FigureRenderer
        ) -> [(shown: String, spoken: String)]? {
            let before = first.categories[row.categoryID] ?? .zero
            let after = second.categories[row.categoryID] ?? .zero
            return figures.texts([
                FigureEntry(hours: before, money: row.first.value, as: .level, estimated: row.estimates.previous),
                FigureEntry(hours: after, money: row.second.value, as: .level, estimated: row.estimates.current),
                FigureEntry(
                    hours: NativeLifeTime.difference(after, before), money: row.change.value, as: .change,
                    estimated: row.estimates.change),
            ])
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

        static func sentence(
            _ comparison: NativeAnalyticsWeekComparison, change time: NativeLifeTimeValue?, locale: Locale
        ) -> (shown: String, spoken: String) {
            let localizer = Localizer(locale: locale)
            let first = OverviewPresentation.period(comparison.first, locale: locale)
            let second = OverviewPresentation.period(comparison.second, locale: locale)
            guard !comparison.change.value.isZero else {
                let text = Localizer.endingOnce(localizer("Expense did not change from \(first) to \(second)."))
                return (text, text)
            }
            let rose = comparison.change.value.isPositive
            let magnitude = comparison.change.negatedIfRepresentable
            let money =
                OverviewPresentation.money(rose ? comparison.change : magnitude)
                .map { localizer.money($0, signed: false) } ?? ""
            let value = time.map { localizer.figure($0, as: .cost) } ?? (shown: money, spoken: money)
            let text = { (amount: String) in
                Localizer.endingOnce(
                    rose
                        ? localizer("Expense rose \(amount) from \(first) to \(second).")
                        : localizer("Expense fell \(amount) from \(first) to \(second)."))
            }
            guard comparison.estimates.change else { return (text(value.shown), text(value.spoken)) }
            return (text("≈\u{00A0}" + value.shown), text(localizer("life.about \(value.spoken)")))
        }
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
                        if textSize.isAccessibilitySize {
                            ForEach(scopes.indices, id: \.self) { index in
                                let item = scopes[index]
                                Button {
                                    session.anchor = item.period.start
                                } label: {
                                    Text(verbatim: NativeAnalyticsText.name(of: item, locale: locale))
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
