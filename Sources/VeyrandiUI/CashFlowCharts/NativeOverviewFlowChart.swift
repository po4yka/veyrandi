#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOverviewFlowChart: View {
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        let snapshot: NativeOverviewSnapshot
        var motion: NativeOverviewChartMotion?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var shownBands: Int?
        @State private var reveal = NativeOverviewChartReveal()
        private let plotHeight: CGFloat = 200
        private let nodeWidth: CGFloat = 12

        private var colors: OverviewColors {
            .init(palette: palette)
        }

        private var categories: [NativeOverviewCategory] {
            NativeOverviewProjection.chartCategoriesIfAvailable(snapshot.categories) ?? snapshot.categories
        }

        private var currency: Currency {
            snapshot.query.reportingCurrency
        }

        static func hiddenTrackCount(parts: Int) -> Int { max(2, parts + 1) }

        private var hiddenTracks: some View {
            let track = colors.ink.opacity(0.10)
            return HStack(alignment: .center, spacing: 52) {
                Capsule().fill(track).frame(width: nodeWidth, height: plotHeight).frame(maxWidth: .infinity)
                VStack(spacing: 6) {
                    ForEach(0..<Self.hiddenTrackCount(parts: categories.count), id: \.self) { _ in
                        Capsule().fill(track).frame(width: nodeWidth)
                    }
                }
                .frame(height: plotHeight)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text.shell("Amounts are hidden"))
        }

        private var needsList: Bool {
            textSize.isAccessibilitySize || snapshot.report.value?.flowTotalsComplete != true
                || categories.contains { !$0.complete || $0.amount.value.isNegative }
        }

        private var isEmpty: Bool {
            guard let report = snapshot.report.value, report.flowTotalsComplete else { return false }
            return report.totals.income.value.isZero && report.totals.netSpending.value.isZero
                && categories.allSatisfy { $0.amount.value.isZero }
        }

        var body: some View {
            Group {
                if hidden {
                    hiddenTracks
                } else if isEmpty {
                    empty
                } else if needsList || flow == nil {
                    VStack(alignment: .leading, spacing: 16) {
                        source.frame(maxWidth: .infinity, alignment: .leading)
                        rows
                    }
                } else {
                    HStack(alignment: .top, spacing: 0) {
                        HStack(alignment: .top, spacing: 10) {
                            source
                            incomeNode
                        }
                        .frame(maxHeight: .infinity, alignment: .top).layoutPriority(1)
                        Spacer(minLength: 56)
                        rows.layoutPriority(1)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .backgroundPreferenceValue(NativeOverviewFlowAnchors.self) {
                        NativeOverviewFlowBands(
                            anchors: $0, weights: weights, source: colors.positive,
                            incomeShare: flow?.incomeShare ?? 1, shortfall: colors.ink, targets: targetColors,
                            shown: shownBands)
                    }
                }
            }
            .accessibilityIdentifier("native.overview.flow")
            .task(
                id: RevealInput(
                    generation: motion?.generation(of: .flow) ?? 0, period: snapshot.query.period, hidden: hidden,
                    reduceMotion: reduceMotion)
            ) {
                await revealBands()
            }
        }

        private struct RevealInput: Hashable {
            let generation: Int
            let period: FinancialDateRange
            let hidden: Bool
            let reduceMotion: Bool
        }

        private func revealBands() async {
            let plays = reveal.plays(
                .flow, motion: motion, period: snapshot.query.period,
                allowed: !reduceMotion && !hidden && !needsList && flow != nil)
            guard plays else {
                shownBands = nil
                return
            }
            shownBands = 0
            defer { shownBands = nil }
            do {
                for index in weights.indices {
                    try Task.checkCancellation()
                    withAnimation(Motion.settle(Motion.long)) { shownBands = index + 1 }
                    try await Task.sleep(for: Motion.stagger * 4)
                }
                try await Task.sleep(for: Motion.long)
            } catch {}
        }

        private var empty: some View {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: "arrow.triangle.branch")
                    .font(Font.allo(.body, weight: .medium)).foregroundStyle(OverviewColors.secondaryLabel)
                    .accessibilityHidden(true)
                Text.shell("No records in \(OverviewPresentation.period(coveredPeriod, locale: locale))")
                    .font(Font.allo(.subheadline)).foregroundStyle(OverviewColors.secondaryLabel)
            }
            .frame(maxWidth: .infinity, minHeight: 120, alignment: .leading)
            .accessibilityElement(children: .combine)
        }

        private var coveredPeriod: FinancialDateRange {
            OverviewPresentation.coveredPeriod(snapshot.query)
        }

        private var incomeNode: some View {
            GeometryReader { proxy in
                VStack(spacing: 0) {
                    Capsule().fill(colors.positive)
                        .frame(height: proxy.size.height * (flow?.incomeShare ?? 0))
                    if shortfall != nil {
                        Capsule().fill(colors.ink)
                            .frame(height: proxy.size.height * (flow?.shortfallShare ?? 0))
                    }
                }
            }
            .frame(width: nodeWidth)
            .frame(maxHeight: .infinity)
            .anchorPreference(key: NativeOverviewFlowAnchors.self, value: .bounds) { [0: $0] }
            .accessibilityHidden(true)
        }

        private var shortfall: ExactQuantity? {
            guard snapshot.report.value?.flowTotalsComplete == true,
                let value = snapshot.report.value?.totals.savings, value.value.isNegative
            else { return nil }
            return value.negatedIfRepresentable
        }

        private var source: some View {
            VStack(alignment: .leading, spacing: 8) {
                Button {
                    shell.open(ledger.spaceID.overviewRoute(in: routeRoot, .flowRecords(.income)))
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        label("Income", color: colors.positive)
                        LumenMoneyText(
                            money: snapshot.report.value?.flowTotalsComplete == true
                                ? OverviewPresentation.money(snapshot.report.value?.totals.income) : nil,
                            currency: currency, size: .row,
                            estimated: snapshot.incomeEstimated)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain).frame(minHeight: 44)
                if let shortfall {
                    VStack(alignment: .leading, spacing: 2) {
                        label("Shortfall", color: OverviewColors.secondaryLabel)
                        LumenMoneyText(
                            money: OverviewPresentation.money(shortfall), currency: currency, size: .row,
                            estimated: snapshot.overviewEstimate(shortfall))
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }

        private func label(_ key: LocalizedStringKey, color: Color) -> some View {
            Text.shell(key).font(Font.allo(.subheadline, weight: .medium)).foregroundStyle(color)
        }

        private var weights: [Double] {
            flow?.targetShares ?? []
        }

        private var flow: OverviewChartGeometry.Flow? {
            OverviewChartGeometry.flow(
                income: snapshot.report.value?.totals.income, expenses: categories.map(\.amount),
                difference: snapshot.report.value?.totals.savings)
        }

        private var targetColors: [Color] {
            categories.map(OverviewColors.category) + [colors.neutral]
        }

    }

    extension NativeOverviewFlowChart {
        private func node(index: Int, color: Color) -> some View {
            let shown = shownBands.map { index < $0 } ?? true
            return Capsule().fill(color).frame(
                width: nodeWidth,
                height: !needsList && weights.indices.contains(index) ? max(8, plotHeight * weights[index]) : 8
            )
            .opacity(shown ? 1 : 0.2)
            .anchorPreference(key: NativeOverviewFlowAnchors.self, value: .bounds) { [index + 1: $0] }
            .accessibilityHidden(true)
        }

        private var rows: some View {
            VStack(alignment: .leading, spacing: 14) {
                ForEach(Array(categories.enumerated()), id: \.offset) { index, category in
                    Button {
                        let selector = OverviewRouteResolution.selector(for: category, scope: .month)
                        shell.open(ledger.spaceID.overviewRoute(in: routeRoot, .categoryRecords(selector)))
                    } label: {
                        row(
                            node: node(index: index, color: OverviewColors.category(category)),
                            name: Text(
                                verbatim: category.name
                                    ?? Localizer(locale: locale)(category.isOther ? "Other" : "No category")),
                            amount: LumenMoneyText(
                                money: category.complete ? OverviewPresentation.money(category.amount) : nil,
                                currency: currency, size: .row, estimated: category.isEstimated))
                    }
                    .buttonStyle(.plain).frame(minHeight: 44)
                }
                if shortfall == nil {
                    Button {
                        shell.open(ledger.spaceID.overviewRoute(in: routeRoot, .flowList))
                    } label: {
                        row(
                            node: node(index: categories.count, color: colors.ink),
                            name: Text.shell("Difference"),
                            amount: LumenMoneyText(
                                money: snapshot.report.value?.flowTotalsComplete == true
                                    ? OverviewPresentation.money(snapshot.report.value?.totals.savings) : nil,
                                currency: currency, size: .row, signed: true,
                                estimated: snapshot.overviewEstimate(snapshot.report.value?.totals.savings)))
                    }
                    .buttonStyle(.plain).frame(minHeight: 44)
                }
            }
        }

        private func row(node: some View, name: Text, amount: LumenMoneyText) -> some View {
            HStack(spacing: 10) {
                node
                VStack(alignment: .leading, spacing: 2) {
                    name.font(Font.allo(.subheadline)).foregroundStyle(OverviewColors.secondaryLabel)
                        .fixedSize(horizontal: false, vertical: true)
                    amount
                }
            }
            .contentShape(.rect)
        }
    }
#endif
