#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCategoryLead: View {
        let category: NativeOverviewCategory
        let covered: FinancialDateRange
        let range: NativeAnalyticsRange
        let history: NativeCategoryHistory?
        let failed: Bool
        @Binding var stop: Int?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Figures private var figures

        private var text: NativeCategoryText { .init(locale: locale, figures: figures) }

        private var total: ExactQuantity? {
            category.complete && !(failed && figures.showsTime) ? category.amount : nil
        }

        private var figure: NativeCategoryText.Figure {
            if let stop, let history { return text.figure(history.steps[stop]) }
            return .init(
                name: OverviewPresentation.period(covered, locale: locale),
                money: total, isEstimated: category.isEstimated,
                life: history?.life, records: category.eventIDs.count)
        }

        var body: some View {
            let figure = figure
            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: figure.name).font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                    LumenMoneyText(
                        money: OverviewPresentation.money(figure.money),
                        currency: OverviewPresentation.money(category.amount)?.currency, size: .hero,
                        estimated: figure.isEstimated, time: text.time(figure)
                    )
                    .contentTransition(.numericText())
                    .lumenPending(figures.showsTime && history == nil && !failed)
                    if !hidden { line(figure) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.analytics.categorySummary")
                .overlay(alignment: Alignment(horizontal: .trailing, vertical: .firstTextBaseline)) {
                    if stop != nil { clear }
                }
                if !failed {
                    NativeCategoryGather(
                        history: history, color: OverviewColors.category(category.color),
                        reserves: category.complete && category.amount.value.isPositive,
                        spoken: text.spoken(figure, hidden: hidden),
                        track: history.flatMap { text.track($0, range: range) }, stop: $stop)
                }
                if !hidden, let history { notices(history) }
            }
        }

        private var clear: some View {
            Button {
                stop = nil
            } label: {
                Image(systemName: "xmark.circle.fill").foregroundStyle(Lumen.secondaryInk)
                    .frame(minWidth: 44, minHeight: 44, alignment: .trailing).contentShape(.rect)
            }
            .buttonStyle(.plain).accessibilityLabel(Text.shell("Clear selection"))
            .accessibilityIdentifier("native.category.clear")
        }

        private func line(_ figure: NativeCategoryText.Figure) -> some View {
            let whole = history.flatMap(text.comparison)
            return ZStack(alignment: .topLeading) {
                if let whole {
                    let sentence = Text(verbatim: whole.shown).fixedSize(horizontal: false, vertical: true)
                    if stop == nil {
                        sentence.accessibilityLabel(Text(verbatim: whole.spoken))
                    } else {
                        sentence.hidden()
                    }
                }
                if whole == nil || stop != nil { Text.shell("\(figure.records) records") }
            }
            .font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
            .lumenPending(history == nil && !failed)
        }

        @ViewBuilder private func notices(_ history: NativeCategoryHistory) -> some View {
            if let rates = NativeDifferenceProjection.missingRates(history.missingRateRows) {
                NativeMissingRatesNotice(rates: rates)
            }
            if category.complete, category.amount.value.isNegative {
                Text.shell("More refunds than spending.")
                    .font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if history.holdsImported { NativeImportedHistoryLine() }
        }
    }

    private struct NativeCategoryGather: View {
        let history: NativeCategoryHistory?
        let color: Color
        let reserves: Bool
        let spoken: String
        let track: String?
        @Binding var stop: Int?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Figures private var figures

        private var quiet: Bool { hidden || figures.showsTime }

        var body: some View {
            if let history {
                let gather = gather(history)
                VStack(spacing: 0) {
                    LumenGatherMark(gather: gather, color: color, track: track, selection: $stop)
                    HStack {
                        Text(verbatim: edge(history.period.start))
                        Spacer(minLength: 8)
                        Text(verbatim: edge(history.period.end))
                    }
                    .font(Font.allo(.footnote)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text.shell("Category spending"))
                .accessibilityValue(Text(verbatim: spoken))
                .accessibilityAdjustableAction { change in
                    let forward = change == .increment
                    if let next = gather.step(from: stop, forward: forward) { stop = next }
                }
                .accessibilityChartDescriptor(
                    NativeTrendDescriptor(
                        points: gather.isFlat ? [] : points(history),
                        title: Localizer(locale: locale)("Cumulative spending"), locale: locale, emptyIsHidden: hidden)
                )
                .accessibilityIdentifier("native.category.gather")
            } else {
                Color.clear.frame(height: reserves && !quiet ? LumenGatherPaint.height : LumenGatherPaint.flat)
            }
        }

        private func gather(_ history: NativeCategoryHistory) -> LumenGather {
            let start = history.period.start
            let count = start.days(to: history.period.end) + 1
            let stops = history.steps.map { start.days(to: $0.period.start)...start.days(to: $0.period.end) }
            let totals = history.levels.compactMap(OverviewChartGeometry.value)
            guard !quiet, !totals.isEmpty, totals.count == history.levels.count else {
                return LumenGather(count: count, now: start.days(to: history.covered.end), stops: stops)
            }
            return LumenGather(
                count: count, totals: totals,
                guide: history.baseline?.levels.compactMap(OverviewChartGeometry.value) ?? [], stops: stops)
        }

        private func points(_ history: NativeCategoryHistory) -> [NativeTrendPoint] {
            history.steps.map { step in
                let level = history.levels[history.period.start.days(to: step.period.end)]
                return NativeTrendPoint(
                    day: step.period.end, value: OverviewChartGeometry.value(level), isCurrent: true,
                    spoken: OverviewPresentation.money(level).map {
                        OverviewPresentation.spoken($0, estimated: step.isEstimated, locale: locale)
                    } ?? "")
            }
        }

        private func edge(_ day: FinancialDate) -> String {
            NativeFinancialDay.display(day)?.formatted(.dateTime.day().month().shown(in: locale)) ?? ""
        }
    }
#endif
