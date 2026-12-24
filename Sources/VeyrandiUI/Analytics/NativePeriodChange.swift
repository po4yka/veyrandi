#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePeriodChange {
        typealias Words = (shown: String, spoken: String)

        struct Row {
            let categoryID: EntityID<VeyrandiCore.Category>?
            let name: String?
            let first: ExactQuantity
            let second: ExactQuantity
            let change: ExactQuantity
            let estimates: NativeSpendingEstimates
            let time: [FigureTime]?

            var size: Double {
                time.map { OverviewChartGeometry.number($0[2].hours) ?? 0 } ?? OverviewChartGeometry.value(change) ?? 0
            }
        }

        let first: FinancialDateRange
        let second: FinancialDateRange
        let firstTotal: ExactQuantity?
        let secondTotal: ExactQuantity?
        let estimates: NativeSpendingEstimates
        let times: (first: FigureTime, second: FigureTime)?
        let rows: [Row]

        init(_ week: NativeAnalyticsWeekComparison, hours: NativeAnalyticsWeekHours?) {
            first = week.first; second = week.second
            firstTotal = week.firstTotal; secondTotal = week.secondTotal
            estimates = week.estimates
            times = hours.map { ($0.previous, $0.current) }
            rows = (hours?.contributions ?? week.contributions).map {
                Row(
                    categoryID: $0.categoryID, name: $0.name, first: $0.first, second: $0.second, change: $0.change,
                    estimates: $0.estimates, time: hours?.contribution($0))
            }
        }

        init(_ month: NativeOverviewMonthChange) {
            first = month.comparisonPeriod; second = month.period
            firstTotal = month.previousTotal; secondTotal = month.total
            estimates = month.estimates
            times = nil
            rows = month.categories.map {
                Row(
                    categoryID: $0.categoryID, name: $0.name, first: $0.previous, second: $0.current, change: $0.change,
                    estimates: $0.estimates, time: nil)
            }
        }

        func figure(in book: LedgerBook?) -> NativeChangeBridgeFigure? {
            guard !rows.isEmpty else { return nil }
            let ends = times.map {
                (OverviewChartGeometry.number($0.first.hours), OverviewChartGeometry.number($0.second.hours))
            }
            guard let start = ends?.0 ?? OverviewChartGeometry.value(firstTotal),
                let end = ends?.1 ?? OverviewChartGeometry.value(secondTotal)
            else { return nil }
            let changes = NativeChangeBridge.closing(rows.map(\.size), first: start, last: end)
            let named = NativeChangeBridge.folds(changes.count) ? NativeChangeBridge.limit - 1 : rows.count
            return .init(
                bridge: .init(first: start, changes: changes, last: end),
                colors: rows.prefix(named).map { Self.color($0.categoryID, in: book) }
                    + (named < changes.count ? [Lumen.secondaryInk] : []), named: named)
        }

        static func category(
            _ id: EntityID<VeyrandiCore.Category>?, in book: LedgerBook?
        ) -> VeyrandiCore.Category? {
            id.flatMap { id in book?.catalog.categories.first { $0.id == id } }
        }

        static func color(_ id: EntityID<VeyrandiCore.Category>?, in book: LedgerBook?) -> Color {
            Lumen.category(category(id, in: book)?.color)
        }
    }

    struct NativePeriodChangeLead: View {
        let sentence: NativePeriodChange.Words
        let change: NativePeriodChange
        let figure: NativeChangeBridgeFigure?
        let old: NativeChangeBridgeFigure?
        let turn: Double
        @State private var selection: Int?
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            VStack(alignment: .leading, spacing: 16) {
                Text(verbatim: sentence.shown).font(Font.allo(.body, weight: .medium))
                    .contentTransition(.identity)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel(Text(verbatim: sentence.spoken))
                if let figure {
                    NativeChangeBridgeChart(old: old, figure: figure, turn: turn, selection: $selection)
                }
                totals.transaction { $0.animation = nil }.geometryGroup()
                if let selection, let figure { readout(selection, named: figure.named) }
            }
            .padding(.vertical, 4)
            .onChange(of: change.second) { selection = nil }
        }

        private var totals: some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
                : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
            return layout {
                total(
                    change.first, change.firstTotal, estimated: change.estimates.previous,
                    time: change.times?.first.text, alignment: .leading)
                if !textSize.isAccessibilitySize { Spacer(minLength: 0) }
                total(
                    change.second, change.secondTotal, estimated: change.estimates.current,
                    time: change.times?.second.text, alignment: textSize.isAccessibilitySize ? .leading : .trailing)
            }
        }

        private func total(
            _ period: FinancialDateRange, _ value: ExactQuantity?, estimated: Bool, time: NativePeriodChange.Words?,
            alignment: HorizontalAlignment
        ) -> some View {
            VStack(alignment: alignment, spacing: 4) {
                Text(verbatim: OverviewPresentation.period(period, locale: locale))
                    .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                if let money = OverviewPresentation.money(value) {
                    OverviewAmount(money: money, prominent: true, estimated: estimated, time: time)
                } else {
                    Text.shell("Unavailable").foregroundStyle(OverviewColors.secondaryLabel)
                }
            }
            .accessibilityElement(children: .combine)
        }

        private func readout(_ index: Int, named: Int) -> some View {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                if index >= named {
                    if change.rows.count > named {
                        Text.shell("\(change.rows.count - named) more categories")
                    } else {
                        Text.shell("Other categories")
                    }
                } else if change.rows.indices.contains(index) {
                    let row = change.rows[index]
                    Text(verbatim: row.name ?? Localizer(locale: locale)("No category"))
                        .frame(maxWidth: .infinity, alignment: .leading)
                    OverviewAmount(
                        money: OverviewPresentation.money(row.change), signed: true, estimated: row.estimates.change,
                        time: row.time?[2].text)
                }
            }
            .font(Font.allo(.subheadline)).accessibilityHidden(true)
        }
    }

    struct NativePeriodChangeRow: View {
        let row: NativePeriodChange.Row
        let category: VeyrandiCore.Category?
        let scale: OverviewSignedScale
        @Environment(\.layoutDirection) private var direction
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.locale) private var locale

        var body: some View {
            HStack(alignment: .top, spacing: 12) {
                NativeEntityMark(identity: category.map(NativeEntityIdentity.of) ?? .uncategorized)
                VStack(alignment: .leading, spacing: 8) {
                    figures
                    NativeOverviewSignedBar(value: row.size, scale: scale, color: Lumen.category(category?.color))
                }
            }
            .padding(.vertical, 4)
            .accessibilityElement(children: .combine)
        }

        private var figures: some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
            return layout {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: row.name ?? Localizer(locale: locale)("No category"))
                    if let old = words(row.first, row.estimates.previous, time: row.time?[0]),
                        let new = words(row.second, row.estimates.current, time: row.time?[1])
                    {
                        Text(verbatim: direction.flow([old.shown, new.shown]))
                            .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                            .accessibilityLabel(Text.shell("Was \(old.spoken), now \(new.spoken)"))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                OverviewAmount(
                    money: OverviewPresentation.money(row.change), prominent: true, signed: true,
                    estimated: row.estimates.change, time: row.time?[2].text)
            }
        }

        private func words(
            _ value: ExactQuantity, _ estimated: Bool, time: FigureTime?
        ) -> NativePeriodChange.Words? {
            if let time { return time.text }
            return OverviewPresentation.money(value).map {
                (
                    NativeAnalyticsText.amount($0, estimated: estimated, locale: locale),
                    OverviewPresentation.spoken($0, estimated: estimated, locale: locale)
                )
            }
        }
    }
#endif
