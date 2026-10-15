#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewFlowChart: View {
        let snapshot: NativeOverviewSnapshot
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

        private var needsList: Bool {
            textSize.isAccessibilitySize || snapshot.report.value?.flowTotalsComplete != true
                || categories.contains { !$0.complete || $0.amount.value.isNegative }
        }

        var body: some View {
            Group {
                if hidden {
                    RoundedRectangle(cornerRadius: 12).fill(colors.ink.opacity(0.10)).frame(height: 160)
                        .accessibilityLabel(Text.shell("Amounts are hidden"))
                } else if needsList || total == 0 {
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
                                        height: 200
                                            * max(
                                                0, OverviewPresentation.geometry(snapshot.report.value?.totals.income))
                                            / total)
                                if let shortfall {
                                    Capsule().fill(colors.ink)
                                        .frame(height: 200 * OverviewPresentation.geometry(shortfall) / total)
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
                NavigationLink {
                    NativeOverviewSourceRecords(
                        eventIDs: Set(snapshot.report.value?.rows.filter(\.income).map(\.event.id) ?? []),
                        title: "Income")
                } label: {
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
            categories.map { max(0, OverviewPresentation.geometry($0.amount)) }
                + (shortfall == nil
                    ? [max(0, OverviewPresentation.geometry(snapshot.report.value?.totals.savings))] : [])
        }
        private var total: Double { weights.reduce(0, +) }

        private func node(index: Int, color: Color) -> some View {
            Capsule().fill(color).frame(
                width: 10, height: !needsList && total > 0 ? max(8, 200 * weights[index] / total) : 8
            )
            .anchorPreference(key: NativeOverviewFlowAnchors.self, value: .bounds) { [index + 1: $0] }
            .accessibilityHidden(true)
        }

        private var rows: some View {
            VStack(alignment: .leading, spacing: 14) {
                ForEach(Array(categories.enumerated()), id: \.offset) { index, category in
                    NavigationLink {
                        NativeOverviewSourceRecords(eventIDs: Set(category.eventIDs), title: "Category")
                    } label: {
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
                    NavigationLink {
                        NativeOverviewCashFlowList(snapshot: snapshot)
                    } label: {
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
