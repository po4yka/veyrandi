#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeRenewalCalendar: View {
        let calendar: NativeSubscriptionCalendar
        let clusters: [NativeChargeCluster]
        let selected: String?
        var focus: NativeSubscriptionPlanRow?
        var isFocusSelected = false
        var excluded: Set<EntityID<Subscription>> = []
        let today: FinancialDate?
        let select: (String) -> Void
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @ScaledMetric(relativeTo: .caption) private var ring: CGFloat = 56
        @Namespace private var highlight
        @State private var width: CGFloat = 0

        private static let spacing: CGFloat = 8
        private static let wide: CGFloat = 560

        private var count: Int {
            if textSize.isAccessibilitySize { return 2 }
            return width < Self.wide ? 4 : 6
        }

        private var fittedRing: CGFloat {
            guard width > 0 else { return 56 }
            return min(ring, (width - Self.spacing * CGFloat(count - 1)) / CGFloat(count) - Self.spacing)
        }

        var body: some View {
            let side = fittedRing
            let scale = NativeChargeCluster.scale(clusters, ring: side)
            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: Self.spacing), count: count),
                spacing: Self.spacing
            ) {
                ForEach(Array(zip(calendar.tiles, clusters)), id: \.0.id) { tile, cluster in
                    NativeRenewalCalendarTile(
                        tile: tile, focus: focus, isSelected: tile.id == selected, today: today, highlight: highlight,
                        action: { select(tile.id) },
                        plate: {
                            NativeChargePlate(cluster: cluster, ring: side, scale: scale) { state(of: $0, in: tile) }
                        })
                }
            }
            .animation(reduceMotion ? nil : Motion.select, value: selected)
            .onGeometryChange(for: CGFloat.self) {
                $0.size.width
            } action: {
                width = $0
            }
            .padding(.vertical, 4)
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text.shell("Renewal calendar"))
            .accessibilityIdentifier("native.chart.renewalCalendar")
        }

        private func state(
            of disc: NativeChargeCluster.Disc, in tile: NativeSubscriptionCalendarTile
        ) -> NativeChargeDiscState {
            if excluded.contains(disc.subscriptionID) { return .gone }
            if let focus {
                guard focus.id == disc.subscriptionID else { return .bead }
                return isFocusSelected ? .chosen : .planned
            }
            guard let selected else { return .planned }
            return selected == tile.id ? .chosen : .dimmed
        }
    }

    private struct NativeRenewalCalendarTile<Plate: View>: View {
        let tile: NativeSubscriptionCalendarTile
        let focus: NativeSubscriptionPlanRow?
        let isSelected: Bool
        let today: FinancialDate?
        let highlight: Namespace.ID
        let action: () -> Void
        @ViewBuilder let plate: Plate
        @Environment(\.locale) private var locale
        @Figures private var figures
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme
        @Environment(\.colorSchemeContrast) private var contrast

        private var colors: OverviewColors { .init(palette: palette) }
        private var text: NativeSubscriptionCostText {
            .init(locale: locale, figures: figures, today: today)
        }

        private func style(strong: Bool) -> AnyShapeStyle {
            strong ? AnyShapeStyle(colors.ink) : AnyShapeStyle(OverviewColors.secondaryLabel)
        }

        var body: some View {
            Button(action: action) {
                VStack(spacing: 4) {
                    Text(verbatim: text.monthMark(tile))
                        .font(Font.allo(.caption, weight: isSelected ? .medium : .regular))
                        .foregroundStyle(style(strong: isSelected))
                    plate
                    Text(verbatim: text.wholeAmount(tile))
                        .font(Font.allo(.subheadline, weight: tile.isAboveAverage ? .medium : .regular))
                        .foregroundStyle(style(strong: tile.isAboveAverage))
                        .monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
                }
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity)
                .background {
                    if isSelected {
                        LumenCalendarTileMetrics.shape
                            .fill(colors.ink.opacity(NativeChartStyle.trackOpacity(scheme)))
                            .strokeBorder(contrast == .increased ? colors.ink : .clear, lineWidth: 2)
                            .matchedGeometryEffect(id: "month", in: highlight)
                    }
                }
                .contentShape(.rect)
            }
            .buttonStyle(LumenCalendarPress())
            .accessibilityLabel(Text(verbatim: text.tileLabel(tile, focus: focus)))
            .accessibilityValue(Text(verbatim: text.tileValue(tile, focus: focus)))
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            .accessibilityIdentifier("native.chart.renewalCalendar.tile.\(tile.id)")
        }
    }

    enum NativeChargeDiscState: Equatable {
        case planned, chosen, dimmed, bead, gone
    }

    private struct NativeChargePlate: View {
        let cluster: NativeChargeCluster
        let ring: CGFloat
        let scale: CGFloat
        let state: (NativeChargeCluster.Disc) -> NativeChargeDiscState
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme
        @Environment(\.displayScale) private var displayScale

        var body: some View {
            let colors = OverviewColors(palette: palette)
            let stripes = NativePlannedStripes.paint(
                color: colors.ink.opacity(NativeChartStyle.plannedStripeOpacity), colorScheme: scheme,
                displayScale: displayScale)
            ZStack {
                Circle().strokeBorder(colors.neutral, lineWidth: NativeRadialPlanCanvas.hairline)
                ForEach(cluster.discs) { disc in
                    NativeChargeDiscMark(
                        disc: disc, state: state(disc), scale: scale, ink: colors.ink, stripes: stripes
                    )
                    .offset(x: disc.center.x * scale, y: disc.center.y * scale)
                }
            }
            .frame(width: ring, height: ring)
            .accessibilityHidden(true)
        }
    }

    private struct NativeChargeDiscMark: View {
        let disc: NativeChargeCluster.Disc
        let state: NativeChargeDiscState
        let scale: CGFloat
        let ink: Color
        let stripes: ImagePaint?
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @ScaledMetric(relativeTo: .caption2) private var lettered: CGFloat = 18

        private static let smallest: CGFloat = 2.5

        private var diameter: CGFloat {
            switch state {
            case .planned, .chosen, .dimmed: 2 * disc.radius * scale
            case .bead: min(2 * disc.radius * scale, max(Self.smallest, 2 * NativeChargeCluster.bead * scale))
            case .gone: 0
            }
        }

        private var opacity: Double {
            switch state {
            case .planned, .chosen: 1
            case .dimmed, .bead: NativeChartStyle.dimOpacity
            case .gone: 0
            }
        }

        var body: some View {
            ZStack {
                Circle().fill(ink.opacity(NativeChartStyle.plannedBaseOpacity))
                if let stripes { Circle().fill(stripes) }
                Circle().strokeBorder(
                    ink.opacity(NativeChartStyle.outlineOpacity), lineWidth: NativeChartStyle.ruleWidth)
                Circle().fill(ink).opacity(state == .chosen ? 1 : 0)
                if 2 * disc.radius * scale >= lettered {
                    NativeSubscriptionLetter(
                        id: disc.subscriptionID, letter: disc.initial, disc: min(diameter, 1.4 * lettered)
                    )
                    .font(Font.allo(.caption2, weight: .medium)).foregroundStyle(.background)
                    .opacity(state == .chosen ? 1 : 0)
                }
            }
            .frame(width: diameter, height: diameter)
            .opacity(opacity)
            .animation(reduceMotion ? nil : Motion.settle(), value: state)
        }
    }

    extension NativeChargeCluster {
        static func make(plan: NativeSubscriptionPlan) -> [NativeChargeCluster] {
            make(
                plan.months.map { month in
                    month.charges.map {
                        .init(
                            id: $0.id, subscriptionID: $0.subscriptionID, name: $0.name,
                            amount: OverviewPresentation.geometry($0.amount))
                    }
                })
        }
    }
#endif
