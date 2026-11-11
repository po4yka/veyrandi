#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewFlowChart: View {
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        let snapshot: NativeOverviewSnapshot
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette
        @Environment(\.dynamicTypeSize) private var textSize
        private var colors: OverviewColors {
            .init(palette: palette)
        }

        private var categories: [NativeOverviewCategory] {
            (try? NativeOverviewProjection.chartCategories(snapshot.categories)) ?? snapshot.categories
        }

        /// The right-hand tracks in hidden mode: one for each part of the grouping and one for Difference.
        static func hiddenTrackCount(parts: Int) -> Int { max(2, parts + 1) }

        /// Hidden mode keeps the tracks only (DESIGN.md section 5): one Income track the full plot height, equal
        /// neutral tracks on the right, and no names, colors, bands, or amounts.
        private var hiddenTracks: some View {
            let track = colors.ink.opacity(0.10)
            return HStack(alignment: .center, spacing: 52) {
                Capsule().fill(track).frame(width: 10, height: 200).frame(maxWidth: .infinity)
                VStack(spacing: 6) {
                    ForEach(0..<Self.hiddenTrackCount(parts: categories.count), id: \.self) { _ in
                        Capsule().fill(track).frame(width: 10)
                    }
                }
                .frame(height: 200)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text.shell("Amounts are hidden"))
        }

        private var needsList: Bool {
            textSize.isAccessibilitySize || snapshot.report.value?.flowTotalsComplete != true
                || categories.contains { !$0.complete || $0.amount.value.isNegative }
        }

        var body: some View {
            Group {
                if hidden {
                    hiddenTracks
                } else if needsList || flow == nil {
                    VStack(alignment: .leading, spacing: 16) {
                        source; rows
                    }
                } else {
                    HStack(alignment: .center, spacing: 52) {
                        HStack(spacing: 8) {
                            source
                            VStack(spacing: 0) {
                                Capsule().fill(colors.positive)
                                    .frame(
                                        height: 200 * (flow?.incomeShare ?? 0))
                                if shortfall != nil {
                                    Capsule().fill(colors.ink)
                                        .frame(height: 200 * (flow?.shortfallShare ?? 0))
                                }
                            }
                            .frame(width: 10, height: 200)
                            .anchorPreference(key: NativeOverviewFlowAnchors.self, value: .bounds) { [0: $0] }
                            .accessibilityHidden(true)
                        }
                        .frame(maxWidth: .infinity)
                        rows.frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .backgroundPreferenceValue(NativeOverviewFlowAnchors.self) {
                        NativeOverviewFlowBands(anchors: $0, weights: weights, color: colors.neutral)
                    }
                }
            }
            .accessibilityIdentifier("native.overview.flow")
        }

        private var shortfall: ExactQuantity? {
            guard snapshot.report.value?.flowTotalsComplete == true,
                let value = snapshot.report.value?.totals.savings, value.value.isNegative
            else { return nil }
            return try? value.scaled(by: .one.negated())
        }

        private var source: some View {
            VStack(alignment: .leading, spacing: 8) {
                NavigationLink(value: ledger.spaceID.overviewRoute(in: routeRoot, .flowRecords(.income))) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text.shell("Income").font(.headline)
                        OverviewAmount(
                            money: snapshot.report.value?.flowTotalsComplete == true
                                ? OverviewPresentation.money(snapshot.report.value?.totals.income) : nil,
                            estimated: snapshot.overviewEstimate(snapshot.report.value?.totals.income))
                    }
                }
                .buttonStyle(.plain).frame(minHeight: 44)
                if let shortfall {
                    Text.shell("Shortfall").font(.subheadline)
                    OverviewAmount(
                        money: OverviewPresentation.money(shortfall), estimated: snapshot.overviewEstimate(shortfall))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }

        private var weights: [Double] {
            flow?.targetShares ?? []
        }
        private var flow: OverviewChartGeometry.Flow? {
            OverviewChartGeometry.flow(
                income: snapshot.report.value?.totals.income, expenses: categories.map(\.amount),
                difference: snapshot.report.value?.totals.savings)
        }

        private func node(index: Int, color: Color) -> some View {
            Capsule().fill(color).frame(
                width: 10, height: !needsList && weights.indices.contains(index) ? max(8, 200 * weights[index]) : 8
            )
            .anchorPreference(key: NativeOverviewFlowAnchors.self, value: .bounds) { [index + 1: $0] }
            .accessibilityHidden(true)
        }

        private var rows: some View {
            VStack(alignment: .leading, spacing: 14) {
                ForEach(Array(categories.enumerated()), id: \.offset) { index, category in
                    NavigationLink(
                        value: ledger.spaceID.overviewRoute(
                            in: routeRoot,
                            .categoryRecords(OverviewRouteResolution.selector(for: category, scope: .month)))
                    ) {
                        HStack {
                            node(index: index, color: OverviewColors.category(category))
                            VStack(alignment: .leading) {
                                Text(
                                    verbatim: category.name
                                        ?? Localizer(locale: locale)(category.isOther ? "Other" : "Uncategorized")
                                )
                                OverviewAmount(
                                    money: category.complete ? OverviewPresentation.money(category.amount) : nil,
                                    estimated: category.isEstimated
                                )
                            }
                        }
                    }
                    .buttonStyle(.plain).frame(minHeight: 44)
                }
                if shortfall == nil {
                    NavigationLink(value: ledger.spaceID.overviewRoute(in: routeRoot, .flowList)) {
                        HStack {
                            node(index: categories.count, color: colors.ink)
                            VStack(alignment: .leading) {
                                Text.shell("Difference")
                                OverviewAmount(
                                    money: snapshot.report.value?.flowTotalsComplete == true
                                        ? OverviewPresentation.money(snapshot.report.value?.totals.savings) : nil,
                                    signed: true,
                                    estimated: snapshot.overviewEstimate(snapshot.report.value?.totals.savings)
                                )
                            }
                        }
                    }
                    .buttonStyle(.plain).frame(minHeight: 44)
                }
            }
        }
    }
#endif
