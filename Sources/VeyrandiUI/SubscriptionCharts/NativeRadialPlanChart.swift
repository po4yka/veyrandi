#if os(iOS)
    import Accessibility
    import Foundation
    import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeRadialPlanItem: Identifiable, Equatable {
        enum Mark: Equatable {
            case month(String)
            case initial(String, owner: EntityID<Subscription>? = nil)
        }

        let id: String
        let value: Double
        let mark: Mark
        let name: String
        let accessibilityLabel: String
        let spoken: String
    }

    struct NativeRadialPlanChart: View {
        let items: [NativeRadialPlanItem]
        @Binding var selection: String?
        let smooth: Bool
        let currency: Currency?
        let title: String
        let summary: String
        var scale: Double?
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.locale) private var locale
        @State private var width: CGFloat = 0

        private var largest: Double { scale ?? items.map(\.value).max() ?? 0 }

        private var fractions: NativeRadialFractions {
            let top = NativeRadialPlanGeometry.ringTop(largest: largest)
            return .init(values: items.map { top > 0 ? $0.value / top : 0 })
        }

        var body: some View {
            Group {
                if !textSize.isAccessibilitySize, width == 0 || Self.targetsFit(items.count, width: width) {
                    chart
                } else {
                    VStack(alignment: .leading) {
                        ForEach(items) { item in
                            Button {
                                selection = selection == item.id ? nil : item.id
                            } label: {
                                LabeledContent(item.name, value: item.spoken)
                                    .frame(minHeight: 44)
                                    .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(Text(verbatim: item.accessibilityLabel))
                            .accessibilityAddTraits(selection == item.id ? .isSelected : [])
                        }
                    }
                }
            }
            .frame(maxWidth: 372)
            .onGeometryChange(for: CGFloat.self) {
                $0.size.width
            } action: {
                width = $0
            }
            .frame(maxWidth: .infinity)
        }

        nonisolated static func targetsFit(_ count: Int, width: CGFloat) -> Bool {
            guard width >= NativeRadialPlanLayout.target else { return false }
            guard count > 1 else { return true }
            let diameter = max(0, width - NativeRadialPlanLayout.target)
            let chord = diameter * sin(.pi / CGFloat(count))
            return chord >= NativeRadialPlanLayout.target * sqrt(2)
        }

        private var chart: some View {
            GeometryReader { geometry in
                let layout = NativeRadialPlanLayout(side: min(geometry.size.width, geometry.size.height))
                ZStack {
                    plot(layout)
                    if !textSize.isAccessibilitySize { ringAmounts(layout) }
                    labels(layout)
                }
                .accessibilityElement(children: .contain)
                .frame(width: layout.side, height: layout.side)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .aspectRatio(1, contentMode: .fit)
            .frame(maxWidth: 372).frame(maxWidth: .infinity)
        }

        private func plot(_ layout: NativeRadialPlanLayout) -> some View {
            NativeRadialPlanCanvas(
                fractions: fractions, radius: layout.plotRadius, smooth: smooth,
                selected: items.firstIndex { $0.id == selection }, side: layout.side
            )
            .id(items.map(\.id))
            .animation(reduceMotion ? nil : Motion.settle(), value: fractions)
            .accessibilityElement(children: .ignore)
            .accessibilityChartDescriptor(
                NativeRadialPlanDescriptor(title: title, summary: summary, items: items, locale: locale)
            )
            .accessibilityIdentifier("native.chart.subscriptionPlan.plot")
            .accessibilitySortPriority(Double(items.count + 1))
        }

        @ViewBuilder private func ringAmounts(_ layout: NativeRadialPlanLayout) -> some View {
            if let currency {
                let amounts = NativeRadialPlanText.ringAmounts(largest: largest)
                ForEach(Array(amounts.enumerated()), id: \.offset) { index, amount in
                    Text(verbatim: NativeRadialPlanText.ringText(amount, currency: currency, locale: locale))
                        .font(Font.allo(.caption2)).monospacedDigit().foregroundStyle(OverviewColors.secondaryLabel)
                        .padding(.horizontal, 4).background(.background.opacity(0.7), in: Capsule())
                        .position(x: layout.center.x, y: layout.center.y - layout.plotRadius * CGFloat(index + 1) / 3)
                        .accessibilityHidden(true)
                }
            }
        }

        private func labels(_ layout: NativeRadialPlanLayout) -> some View {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                let direction = NativeRadialPlanGeometry.direction(index: index, count: items.count)
                NativeRadialPlanLabel(item: item, selected: item.id == selection) {
                    selection = selection == item.id ? nil : item.id
                }
                .position(
                    x: layout.center.x + direction.x * layout.labelRadius,
                    y: layout.center.y + direction.y * layout.labelRadius
                )
                .accessibilitySortPriority(Double(items.count - index))
            }
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        }
    }

    private struct NativeRadialPlanLayout {
        static let target: CGFloat = 44
        let side: CGFloat

        var center: CGPoint { CGPoint(x: side / 2, y: side / 2) }
        var labelRadius: CGFloat { max(0, side / 2 - Self.target / 2) }
        var plotRadius: CGFloat { max(0, labelRadius - Self.target / 2 - 4) }
    }

    private struct NativeRadialPlanLabel: View {
        let item: NativeRadialPlanItem
        let selected: Bool
        let action: () -> Void
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme
        @ScaledMetric(relativeTo: .caption) private var disc: CGFloat = 26

        private var colors: OverviewColors { .init(palette: palette) }
        private var track: Color { colors.ink.opacity(NativeChartStyle.trackOpacity(scheme)) }

        var body: some View {
            Button(action: action) {
                mark.frame(minWidth: NativeRadialPlanLayout.target, minHeight: NativeRadialPlanLayout.target)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(verbatim: item.accessibilityLabel))
            .accessibilityAddTraits(selected ? .isSelected : [])
            .accessibilityIdentifier("native.chart.subscriptionPlan.spoke.\(item.id)")
        }

        @ViewBuilder private var mark: some View {
            switch item.mark {
            case .month(let text):
                Text(verbatim: text).font(Font.allo(.caption)).fontWeight(selected ? .medium : .regular)
                    .foregroundStyle(
                        selected ? AnyShapeStyle(colors.ink) : AnyShapeStyle(OverviewColors.secondaryLabel)
                    )
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(selected ? track : Color.clear, in: Capsule())
            case .initial(let text, let id):
                NativeSubscriptionLetter(id: id, letter: text, disc: disc)
                    .font(Font.allo(.caption, weight: .medium))
                    .foregroundStyle(
                        selected ? AnyShapeStyle(BackgroundStyle()) : AnyShapeStyle(OverviewColors.secondaryLabel)
                    )
                    .frame(width: disc, height: disc)
                    .background(selected ? colors.ink : track, in: Circle())
            }
        }
    }

    private struct NativeRadialPlanDescriptor: AXChartDescriptorRepresentable {
        let title: String
        let summary: String
        let items: [NativeRadialPlanItem]
        let locale: Locale

        func makeChartDescriptor() -> AXChartDescriptor {
            let localizer = Localizer(locale: locale)
            let categories = NativeRadialPlanText.categories(items.map(\.name))
            let xAxis = AXCategoricalDataAxisDescriptor(
                title: localizer("Subscription plan"), categoryOrder: categories)
            let yAxis = AXNumericDataAxisDescriptor(
                title: localizer("Planned amount"), range: 0...(items.map(\.value).max() ?? 0), gridlinePositions: []
            ) { number in
                items.min { abs($0.value - number) < abs($1.value - number) }?.spoken ?? ""
            }
            let series = AXDataSeriesDescriptor(
                name: title, isContinuous: false,
                dataPoints: zip(categories, items).map { category, item in
                    AXDataPoint(x: category, y: item.value, additionalValues: [], label: item.spoken)
                })
            return AXChartDescriptor(
                title: title, summary: summary, xAxis: xAxis, yAxis: yAxis, additionalAxes: [], series: [series])
        }
    }
#endif
