#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOverviewMonthChangePage: View {
        let month: NativeOverviewMonthChange
        @State private var showsAll = false
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            LumenList {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else {
                    summary
                    if !month.categories.isEmpty { factors }
                }
            }
            .accessibilityIdentifier("native.overview.month.page")
            .navigationTitle(Text.shell("Compared with last month")).toolbarTitleDisplayMode(.inline)
        }

        private var summary: some View {
            Section {
                Text(verbatim: sentence)
                    .font(Font.allo(.body, weight: .medium))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel(
                        Text(verbatim: NativeOverviewMonthText.change(month, locale: locale, spoken: true)))
                NativeOverviewMonthTotal(
                    period: month.comparisonPeriod, total: month.previousTotal, estimated: month.estimates.previous)
                NativeOverviewMonthTotal(
                    period: month.period, total: month.total, estimated: month.estimates.current)
            }
        }

        private var factors: some View {
            let rest = showsAll ? nil : month.rest
            let rows = showsAll ? month.categories[...] : month.leading
            let scale = OverviewSignedScale(
                (rows.map(\.change) + [rest?.change].compactMap(\.self)).compactMap(OverviewChartGeometry.value))
            return Section {
                ForEach(rows, id: \.categoryID) { row in
                    NavigationLink(
                        value: ledger.spaceID.overviewRoute(
                            in: routeRoot, .monthChangeRecords(categoryID: row.categoryID?.rawValue))
                    ) {
                        NativeOverviewMonthFactor(
                            name: row.name ?? Localizer(locale: locale)("No category"), previous: row.previous,
                            current: row.current, change: row.change, estimates: month.estimates,
                            color: OverviewColors.category(row.color), scale: scale, symbol: "chevron.forward")
                    }
                    .navigationLinkIndicatorVisibility(.hidden)
                    .accessibilityIdentifier(
                        "native.overview.month.category." + (row.categoryID?.rawValue.uuidString ?? "none"))
                }
                if let rest {
                    Button {
                        showsAll = true
                    } label: {
                        NativeOverviewMonthFactor(
                            name: Localizer(locale: locale)("\(rest.count) more categories"), previous: rest.previous,
                            current: rest.current, change: rest.change, estimates: month.estimates,
                            color: Lumen.secondaryInk, scale: scale, symbol: "chevron.down")
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("native.overview.month.more")
                }
            } header: {
                Text.shell("Change by category").foregroundStyle(Lumen.secondaryInk)
            }
        }

        private var sentence: String {
            let period = OverviewPresentation.period(month.comparisonPeriod, locale: locale)
            let joined =
                period
                .replacing(" ", with: "\u{00A0}", maxReplacements: 1)
                .replacing("\u{2009}", with: "\u{202F}")
                .replacing(/[–—]/) { "\u{2060}\($0.output)\u{2060}" }
            return NativeOverviewMonthText.change(month, locale: locale, spoken: false).replacing(period, with: joined)
        }
    }

    private struct NativeOverviewMonthFactor: View {
        @Environment(\.layoutDirection) private var layoutDirection
        let name: String
        let previous: ExactQuantity
        let current: ExactQuantity
        let change: ExactQuantity
        let estimates: NativeSpendingEstimates
        let color: Color
        let scale: OverviewSignedScale
        let symbol: String
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.locale) private var locale

        var body: some View {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 8) {
                    figures
                    NativeOverviewSignedBar(
                        value: OverviewChartGeometry.value(change) ?? 0, scale: scale, color: color)
                }
                Image(systemName: symbol).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    .frame(width: 16)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, 4)
            .contentShape(.rect)
            .accessibilityElement(children: .combine)
        }

        private var figures: some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
            return layout {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: name)
                    if let old = OverviewPresentation.money(previous), let new = OverviewPresentation.money(current) {
                        Text(
                            verbatim: layoutDirection.flow([
                                shown(old, estimates.previous), shown(new, estimates.current),
                            ])
                        )
                        .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                        .accessibilityLabel(
                            Text.shell(
                                "Was \(spoken(old, estimates.previous)), now \(spoken(new, estimates.current))"))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                OverviewAmount(
                    money: OverviewPresentation.money(change), prominent: true, signed: true,
                    estimated: estimates.change)
            }
        }

        private func shown(_ money: Money, _ estimated: Bool) -> String {
            NativeAnalyticsText.amount(money, estimated: estimated, locale: locale)
        }

        private func spoken(_ money: Money, _ estimated: Bool) -> String {
            OverviewPresentation.spoken(money, estimated: estimated, locale: locale)
        }
    }

    private struct NativeOverviewSignedBar: View {
        let value: Double
        let scale: OverviewSignedScale
        let color: Color
        @Environment(\.layoutDirection) private var direction

        var body: some View {
            GeometryReader { geometry in
                let width = geometry.size.width
                let bar = scale.bar(value, width: width, minimum: 4)
                ZStack(alignment: .leading) {
                    Capsule().fill(LumenTrack(ink: Color.primary)).frame(height: 8)
                    Capsule().fill(color).frame(width: bar.length, height: 8).offset(x: bar.start)
                    Rectangle().fill(Lumen.secondaryInk).frame(width: 1, height: 16)
                        .offset(x: max(0, min(scale.zero(width: width, minimum: 4), width - 1)))
                }
                .frame(maxHeight: .infinity)
            }
            .frame(height: 16)
            .environment(\.layoutDirection, .leftToRight)
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
            .accessibilityHidden(true)
        }
    }

    private struct NativeOverviewMonthTotal: View {
        let period: FinancialDateRange
        let total: ExactQuantity?
        let estimated: Bool
        @Environment(\.locale) private var locale

        var body: some View {
            LabeledContent {
                if let money = OverviewPresentation.money(total) {
                    OverviewAmount(money: money, estimated: estimated)
                } else {
                    Text.shell("Unavailable").foregroundStyle(OverviewColors.secondaryLabel)
                }
            } label: {
                Text(verbatim: OverviewPresentation.period(period, locale: locale))
            }
        }
    }

    struct NativeOverviewMonthChangeRecords: View {
        let month: NativeOverviewMonthChange
        let category: NativeOverviewMonthChange.Category
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            LumenList {
                if !hidden,
                    let chip = SummaryChip.categoryTitle(category.categoryID?.rawValue, in: ledger.book, locale: locale)
                {
                    NativeTitleChip(chip: chip)
                }
                records(
                    category.previousRecords, period: month.comparisonPeriod, total: category.previous,
                    estimated: month.estimates.previous)
                records(
                    category.currentRecords, period: month.period, total: category.current,
                    estimated: month.estimates.current)
            }
            .accessibilityIdentifier("native.overview.month.records")
            .navigationTitle(Text.shell("Category")).toolbarTitleDisplayMode(.inline)
        }

        private func records(
            _ ids: [EntityID<LedgerEvent>], period: FinancialDateRange, total: ExactQuantity, estimated: Bool
        ) -> some View {
            let ids = Set(ids)
            let events = (ledger.book?.events ?? []).filter {
                ids.contains($0.id) && $0.metadata.state.hasFinancialEffect
            }
            .sorted(by: NativeTransactionQuery.newestFirst)
            return Section {
                if !hidden { NativeOverviewMonthTotal(period: period, total: total, estimated: estimated) }
                ForEach(events, id: \.id) { event in
                    NavigationLink(
                        value: ShellRoute.transactionEvent(
                            root: routeRoot, spaceID: ledger.spaceID.rawValue, eventID: event.id.rawValue)
                    ) {
                        NativeTransactionRow(event: event)
                    }
                    .accessibilityIdentifier("native.overview.source." + event.id.rawValue.uuidString)
                }
            } header: {
                if hidden {
                    Text(verbatim: OverviewPresentation.period(period, locale: locale))
                        .foregroundStyle(Lumen.secondaryInk)
                }
            }
        }
    }
#endif
