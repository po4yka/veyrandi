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
                let block = NativeAnalyticsHours.of(report, figures.basis)?.spectrum(report.categories, figures)
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell("Expense").font(.subheadline).foregroundStyle(OverviewColors.secondaryLabel)
                    LumenMoneyText(
                        money: OverviewPresentation.money(report.expense), currency: currency?.value?.reportingCurrency,
                        size: .hero, estimated: report.estimate.expense,
                        time: block.map {
                            NativeAnalyticsText.approximate(
                                $0.total, estimated: report.estimate.expense, locale: locale)
                        }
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

        static func groups(_ categories: [NativeOverviewCategory]) -> [NativeOverviewCategory] {
            NativeOverviewProjection.chartCategoriesIfAvailable(categories) ?? Array(categories.prefix(5))
        }

        private var grouped: [NativeOverviewCategory]? {
            NativeOverviewProjection.chartCategoriesIfAvailable(categories)
        }

        private var groups: [NativeOverviewCategory] { Self.groups(categories) }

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
            let time = block?.parts[category.selectionKey].map {
                NativeAnalyticsText.approximate($0, estimated: category.isEstimated, locale: locale).shown
            }
            let amount =
                time
                ?? money.map {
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

    struct NativeAnalyticsTimeBlock {
        let total: (shown: String, spoken: String)
        let parts: [NativeOverviewCategoryKey: (shown: String, spoken: String)]
    }

    struct NativeAnalyticsHours {
        let income: ExactRational?
        let expense: ExactRational?
        let categories: [EntityID<VeyrandiCore.Category>?: ExactRational]

        var difference: ExactRational? { NativeLifeTime.difference(income, expense) }

        init(_ parts: [NativeLifeTimePart], incomeComplete: Bool, expenseComplete: Bool, basis: NativeLifeTime) {
            let flow = basis.flow(parts)
            income = incomeComplete ? flow.income : nil
            expense = expenseComplete ? flow.expense : nil
            categories = expenseComplete ? flow.categories : [:]
        }

        static func of(_ report: NativeAnalyticsReport, _ basis: NativeLifeTime?) -> Self? {
            basis.map {
                .init(
                    report.life.parts, incomeComplete: report.life.incomeComplete,
                    expenseComplete: report.life.expenseComplete, basis: $0)
            }
        }

        static func of(
            _ report: NativeAnalyticsReport, period: FinancialDateRange, _ basis: NativeLifeTime?
        ) -> Self? {
            basis.map {
                .init(
                    report.life.parts.filter { period.start <= $0.date && $0.date <= period.end },
                    incomeComplete: report.life.incomeComplete, expenseComplete: report.life.expenseComplete,
                    basis: $0)
            }
        }

        func texts(_ figures: FigureRenderer) -> [(shown: String, spoken: String)]? {
            figures.texts([
                NativeFigure(.hours(income), as: .income), NativeFigure(.hours(expense), as: .level),
                NativeFigure(.hours(difference), as: .change),
            ])
        }

        func spectrum(_ categories: [NativeOverviewCategory], _ figures: FigureRenderer) -> NativeAnalyticsTimeBlock? {
            let groups = NativeAnalyticsSpectrum.groups(categories)
            let named = Set(groups.filter { !$0.isOther }.map(\.categoryID))
            let shown = groups.filter(\.complete)
            let rest = self.categories.filter { !named.contains($0.key) }.values
            let other = rest.isEmpty ? nil : rest.reduce(ExactRational?.some(.zero)) { NativeLifeTime.sum($0, $1) }
            let parts = shown.map { $0.isOther ? other : self.categories[$0.categoryID] }
            let all = [expense] + parts
            guard let texts = figures.texts(all.map { NativeFigure(.hours($0), as: .level) }) else { return nil }
            let keyed = zip(shown.map(\.selectionKey), texts.dropFirst())
            return NativeAnalyticsTimeBlock(total: texts[0], parts: Dictionary(keyed) { first, _ in first })
        }
    }

    struct NativeAnalyticsWeekHours {
        let first: NativeLifeTimeFlow
        let second: NativeLifeTimeFlow

        static func of(_ comparison: NativeAnalyticsWeekComparison, _ figures: FigureRenderer) -> Self? {
            guard let first = figures.basis?.expense(comparison.firstLife),
                let second = figures.basis?.expense(comparison.secondLife),
                NativeLifeTime.follows(
                    NativeLifeTime.difference(second.expense, first.expense), comparison.change.value) != nil
            else { return nil }
            return .init(first: first, second: second)
        }

        func totals(_ figures: FigureRenderer) -> [NativeLifeTimeValue]? {
            figures.times([
                NativeFigure(.hours(first.expense), as: .level), NativeFigure(.hours(second.expense), as: .level),
                NativeFigure(.hours(NativeLifeTime.difference(second.expense, first.expense)), as: .cost),
            ])
        }

        func contribution(
            _ row: NativeAnalyticsContribution, _ figures: FigureRenderer
        ) -> [(shown: String, spoken: String)]? {
            let before = first.categories[row.categoryID] ?? .zero
            let after = second.categories[row.categoryID] ?? .zero
            guard NativeLifeTime.follows(NativeLifeTime.difference(after, before), row.change.value) != nil else {
                return nil
            }
            return figures.texts([
                NativeFigure(.hours(before), as: .level), NativeFigure(.hours(after), as: .level),
                NativeFigure(.hours(NativeLifeTime.difference(after, before)), as: .change),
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

        static func approximate(
            _ time: (shown: String, spoken: String), estimated: Bool, locale: Locale
        ) -> (shown: String, spoken: String) {
            guard estimated else { return time }
            return ("≈\u{00A0}" + time.shown, Localizer(locale: locale)("About \(time.spoken)"))
        }

        static func sentence(
            _ comparison: NativeAnalyticsWeekComparison, change time: NativeLifeTimeValue?, locale: Locale
        ) -> (shown: String, spoken: String) {
            let localizer = Localizer(locale: locale)
            let first = OverviewPresentation.period(comparison.first, locale: locale)
            let second = OverviewPresentation.period(comparison.second, locale: locale)
            let hours = time?.number.decimalValue
            guard hours.map({ !$0.isZero }) ?? !comparison.change.value.isZero else {
                let text = localizer("Expense did not change from \(first) to \(second).")
                return (text, text)
            }
            let rose = hours.map { $0 > 0 } ?? comparison.change.value.isPositive
            let magnitude = comparison.change.negatedIfRepresentable
            let money =
                OverviewPresentation.money(rose ? comparison.change : magnitude)
                .map { localizer.money($0, signed: false) } ?? ""
            let value = time.map { localizer.figure($0, as: .cost) } ?? (shown: money, spoken: money)
            let prefix = comparison.isEstimated ? "≈\u{00A0}" : ""
            let text = { (amount: String) in
                rose
                    ? localizer("Expense rose \(prefix + amount) from \(first) to \(second).")
                    : localizer("Expense fell \(prefix + amount) from \(first) to \(second).")
            }
            return (text(value.shown), text(value.spoken))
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
