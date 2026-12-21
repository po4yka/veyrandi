import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacAnalyticsLead: View {
    let report: NativeAnalyticsReport
    let currency: Currency
    let showCategories: () -> Void
    let showRecords: MacShowRecords
    @Environment(\.amountsHidden) private var hidden

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: 24) {
                    summary.fixedSize()
                    spectrum.frame(minWidth: 350)
                }
                VStack(alignment: .leading, spacing: 12) {
                    summary; spectrum
                }
            }
            if !hidden {
                if !report.missingRateRows.isEmpty {
                    Button("Some exchange rates are missing.") {
                        showRecords(
                            report.missingRateRows.map(\.event.id), name: Text("Records without a rate"),
                            period: report.covered)
                    }
                } else if !report.gaps.isEmpty {
                    Text("Some values are unavailable.").foregroundStyle(.secondary)
                }
                if report.holdsImported { Label("Includes imported history", systemImage: "tray.and.arrow.down") }
            }
        }.macVeil()
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Cash flow").font(Font.allo(.body, weight: .medium))
            Text("Spending").foregroundStyle(.secondary)
            LumenMoneyText(
                money: report.expense?.quantizedMoney?.money, currency: currency, estimated: report.estimate.expense
            )
            .accessibilityIdentifier("analyticsSpending")
            LabeledContent("Income") {
                LumenMoneyText(
                    money: report.income?.quantizedMoney?.money, currency: currency, size: .row,
                    estimated: report.estimate.income)
            }
            LabeledContent("Difference") {
                LumenMoneyText(
                    money: report.difference?.quantizedMoney?.money, currency: currency, size: .row,
                    estimated: report.estimate.difference)
            }
        }
    }

    private var spectrum: some View {
        MacAnalyticsSpectrum(report: report) { group in
            if group.isOther {
                showCategories()
            } else {
                showRecords(group.eventIDs, name: group.macName, period: report.covered)
            }
        }
    }
}

private struct MacAnalyticsSpectrum: View {
    let report: NativeAnalyticsReport
    let open: (NativeOverviewCategory) -> Void
    @Environment(\.amountsHidden) private var hidden
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.layoutDirection) private var direction
    @State private var width = 350.0
    @State private var focus: Int?
    @ScaledMetric(relativeTo: .subheadline) private var row: CGFloat = 44

    var body: some View {
        let values = report.categories
        let groups = NativeOverviewProjection.chartCategoriesIfAvailable(values)
        let grouped = groups ?? values
        let state = LumenSpectrumShares.state(
            hidden: hidden,
            amounts: values.map { $0.complete ? OverviewChartGeometry.value($0.amount) : nil },
            percents: report.expense != nil && groups != nil && grouped.allSatisfy { $0.compactPercent != nil })
        let layout = layout(grouped, state)
        Group {
            if state == .hidden || state == .empty {
                VStack(alignment: .leading, spacing: 8) {
                    fan(grouped, state, layout)
                    Text(state == .hidden ? LocalizedStringKey("Amounts hidden") : "No spending in this period")
                        .foregroundStyle(.secondary)
                }
            } else if state != .shares || textSize.isAccessibilitySize || layout.steepest >= 1 || grouped.count < 2 {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(grouped.indices, id: \.self) { index in
                        label(grouped[index], index: index, shares: state == .shares && grouped.count > 1)
                    }
                }
            } else {
                fan(grouped, state, layout)
            }
        }
        .frame(maxWidth: LumenSpectrumLayout.limit, alignment: .leading)
        .onGeometryChange(for: Double.self) {
            Double($0.size.width)
        } action: {
            width = $0
        }
        .onChange(of: state) { focus = nil }
        .frame(maxWidth: .infinity)
    }

    private func layout(_ groups: [NativeOverviewCategory], _ state: LumenSpectrumState) -> LumenSpectrumLayout {
        let counts: [Int]
        switch state {
        case .shares:
            counts = LumenSpectrumShares.threads(groups.map { OverviewChartGeometry.value($0.amount) ?? 0 })
        case .hidden:
            counts = textSize.isAccessibilitySize ? [] : LumenSpectrumShares.hidden(groups: groups.count)
        default: counts = []
        }
        return .init(counts: counts, width: min(width, LumenSpectrumLayout.limit), row: Double(row))
    }

    private func fan(_ groups: [NativeOverviewCategory], _ state: LumenSpectrumState, _ layout: LumenSpectrumLayout)
        -> some View
    {
        let heights = layout.heights
        let colors = state == .shares ? groups.map { Lumen.category($0.color) } : []
        return ZStack(alignment: .topLeading) {
            Button {
                if state == .shares, let focus, groups.indices.contains(focus) { open(groups[focus]) }
            } label: {
                LumenSpectrumMark(layout: layout, colors: colors, state: state, focus: focus)
                    .environment(\.layoutDirection, .leftToRight)
                    .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
                    .contentShape(.rect)
            }.buttonStyle(.plain).focusable(false).accessibilityHidden(true)
                .onContinuousHover { phase in
                    if state == .shares, case .active(let point) = phase {
                        focus = index(at: point, in: layout)
                    } else {
                        focus = nil
                    }
                }
            VStack(alignment: .leading, spacing: 0) {
                ForEach(heights.indices, id: \.self) { index in
                    if heights[index] > 0 {
                        Group {
                            if state == .hidden {
                                Capsule().fill(Lumen.secondaryInk.opacity(0.3)).frame(width: 64, height: 6)
                                    .accessibilityHidden(true)
                            } else {
                                label(groups[index], index: index, shares: true)
                            }
                        }.frame(width: layout.text, height: heights[index], alignment: .leading)
                    }
                }
            }.padding(.leading, layout.finish + 8).padding(.top, (layout.height - heights.reduce(0, +)) / 2)
        }.frame(height: layout.height)
    }

    private func index(at point: CGPoint, in layout: LumenSpectrumLayout) -> Int? {
        layout.group(at: CGPoint(x: direction == .rightToLeft ? layout.width - point.x : point.x, y: point.y))
    }

    private func label(_ group: NativeOverviewCategory, index: Int, shares: Bool) -> some View {
        Button {
            open(group)
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                MacAnalyticsCategoryName(group: group).lineLimit(1)
                HStack(spacing: 4) {
                    LumenMoneyText(
                        money: group.complete ? group.amount.quantizedMoney?.money : nil, size: .row,
                        estimated: group.isEstimated)
                    if shares, let percent = group.compactPercent {
                        Text(percent.decimalValue / 100, format: .percent)
                    }
                }.font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
            }
            .frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
            .accessibilityElement(children: .combine)
        }.buttonStyle(.plain)
            .onHover { focus = $0 ? index : nil }
            .accessibilityIdentifier("analyticsCategory\(index)")
    }
}

struct MacAnalyticsCategoryName: View {
    let group: NativeOverviewCategory
    var body: some View { group.macName }
}
