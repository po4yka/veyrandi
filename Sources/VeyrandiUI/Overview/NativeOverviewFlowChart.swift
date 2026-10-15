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
                } else if needsList {
                    VStack(alignment: .leading, spacing: 16) {
                        source; rows
                    }
                } else {
                    HStack(alignment: .center, spacing: 8) {
                        source
                        GeometryReader { geometry in
                            let count = max(1, categories.count + 1)
                            ForEach(0..<count, id: \.self) { index in
                                Path { path in
                                    let end = geometry.size.height * (CGFloat(index) + 0.5) / CGFloat(count)
                                    path.move(to: .init(x: 0, y: geometry.size.height / 2))
                                    path.addCurve(
                                        to: .init(x: geometry.size.width, y: end),
                                        control1: .init(x: geometry.size.width * 0.45, y: geometry.size.height / 2),
                                        control2: .init(x: geometry.size.width * 0.55, y: end)
                                    )
                                }
                                .stroke(
                                    index == count - 1 ? colors.neutral : OverviewColors.category(categories[index]),
                                    style: .init(lineWidth: ribbonWidth(index), lineCap: .round)
                                )
                            }
                        }
                        .frame(width: 58).accessibilityHidden(true)
                        rows.frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(minHeight: CGFloat(categories.count + 1) * 56)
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
                Text.shell("Income").font(.headline)
                OverviewAmount(
                    money: snapshot.report.value?.flowTotalsComplete == true
                        ? OverviewPresentation.money(snapshot.report.value?.totals.income) : nil,
                    estimated: snapshot.overviewEstimate(snapshot.report.value?.totals.income)
                )
                if let shortfall {
                    Text.shell("Shortfall").font(.subheadline)
                    OverviewAmount(
                        money: OverviewPresentation.money(shortfall), estimated: snapshot.overviewEstimate(shortfall))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }

        private func ribbonWidth(_ index: Int) -> CGFloat {
            let values = categories.map { max(0, OverviewPresentation.geometry($0.amount)) }
            let difference = max(0, OverviewPresentation.geometry(snapshot.report.value?.totals.savings))
            let amounts = values + [difference]
            let total = amounts.reduce(0, +)
            guard total > 0 else { return 2 }
            return 50 * amounts[index] / total
        }

        private var rows: some View {
            VStack(alignment: .leading, spacing: 14) {
                ForEach(Array(categories.enumerated()), id: \.offset) { _, category in
                    NavigationLink {
                        NativeOverviewSourceRecords(eventIDs: Set(category.eventIDs), title: "Category")
                    } label: {
                        HStack {
                            RoundedRectangle(cornerRadius: 3).fill(OverviewColors.category(category)).frame(width: 5)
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
                    .buttonStyle(.plain)
                }
                VStack(alignment: .leading) {
                    Text.shell("Difference")
                    OverviewAmount(
                        money: snapshot.report.value?.flowTotalsComplete == true
                            ? OverviewPresentation.money(snapshot.report.value?.totals.savings) : nil, signed: true,
                        estimated: snapshot.overviewEstimate(snapshot.report.value?.totals.savings)
                    )
                }
            }
        }
    }
#endif
