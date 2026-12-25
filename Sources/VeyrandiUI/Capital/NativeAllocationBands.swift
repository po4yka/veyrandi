#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    extension NativePortfolioReview {
        var ranked: [Line] {
            let shares = lines.compactMap { line in line.currentWeight.map { (line: line, share: $0) } }
            guard shares.count == lines.count else { return lines }
            do {
                return try shares.sorted { try $0.share.compared(to: $1.share) == .orderedDescending }.map(\.line)
            } catch {
                return lines
            }
        }
    }

    struct NativeAllocationShare: Equatable, Identifiable, Sendable {
        let id: EntityID<Asset>
        let current: Double?
        let target: Double?

        init(_ line: NativePortfolioReview.Line) {
            id = line.asset
            current = line.currentWeight.flatMap(OverviewChartGeometry.number)
            target = line.target.map(NativeChartValue.plotted)
        }

        static func strength(_ rank: Int) -> Double { max(0.5, 1 - Double(rank) * 0.17) }
    }

    struct NativeAllocationBands: View {
        let shares: [NativeAllocationShare]
        @Binding var selection: EntityID<Asset>?
        @State private var width: CGFloat = 0
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.colorScheme) private var scheme
        @Environment(\.layoutDirection) private var direction
        @Environment(\.nativePalette) private var palette

        var body: some View {
            let ink = OverviewColors(palette: palette).ink
            VStack(alignment: .leading, spacing: 8) {
                if hasTargets { title("Current") }
                NativeAllocationMark(
                    values: NativeRadialFractions(values: shares.flatMap { [$0.current ?? 0, $0.target ?? 0] }),
                    linked: shares.map { $0.current != nil && $0.target != nil },
                    hasTargets: hasTargets, selected: shares.firstIndex { $0.id == selection }, ink: ink,
                    track: NativeChartStyle.trackOpacity(scheme), plain: contrast == .increased
                )
                .id(shares.map(\.id))
                .frame(height: hasTargets ? NativeAllocationMark.height : NativeAllocationMark.bar)
                .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
                .padding(.vertical, hasTargets ? 0 : 8).contentShape(.rect)
                .onGeometryChange(for: CGFloat.self) {
                    $0.size.width
                } action: {
                    width = $0
                }
                .gesture(SpatialTapGesture().onEnded { choose(at: $0.location) })
                .animation(reduceMotion ? nil : Motion.settle(Motion.short), value: selection)
                .nativeScrubHaptic(selection)
                .padding(.vertical, hasTargets ? 0 : -8)
                if hasTargets { title("Target") }
            }
            .accessibilityHidden(true)
        }

        private var hasTargets: Bool { shares.contains { $0.target != nil } }

        private func title(_ key: LocalizedStringKey) -> some View {
            Text.shell(key).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
        }

        private func choose(at point: CGPoint) {
            let offset = direction == .rightToLeft ? width - point.x : point.x
            let upper = !hasTargets || point.y < NativeAllocationMark.height / 2
            let edges = NativeAllocationMark.edges(
                shares.map { (upper ? $0.current : $0.target) ?? 0 }, in: width)
            let index = edges.firstIndex { !$0.isEmpty && $0.contains(offset) }
            let chosen = index.map { shares[$0].id }
            selection = chosen == selection ? nil : chosen
        }
    }

    private struct NativeAllocationMark: View, Animatable {
        static let bar: CGFloat = 28
        static let height: CGFloat = 128
        var values: NativeRadialFractions
        let linked: [Bool]
        let hasTargets: Bool
        let selected: Int?
        let ink: Color
        let track: Double
        let plain: Bool

        var animatableData: NativeRadialFractions {
            get { values }
            set { values = newValue }
        }

        static func edges(_ fractions: [Double], in width: CGFloat) -> [Range<CGFloat>] {
            typealias Strip = LumenCategoryStrip<Int, EmptyView>
            var widths = Strip.widths(fractions.filter { $0 > 0 }, in: width)[...]
            var start: CGFloat = 0
            return fractions.map { fraction in
                guard fraction > 0, let part = widths.popFirst() else { return start..<start }
                defer { start += part + Strip.gap }
                return start..<(start + part)
            }
        }

        private static func ribbon(from upper: Range<CGFloat>, to lower: Range<CGFloat>, floor: CGFloat) -> Path {
            let middle = (bar + floor) / 2
            return Path { path in
                path.move(to: CGPoint(x: upper.lowerBound, y: bar + 2))
                path.addCurve(
                    to: CGPoint(x: lower.lowerBound, y: floor - 2),
                    control1: CGPoint(x: upper.lowerBound, y: middle),
                    control2: CGPoint(x: lower.lowerBound, y: middle))
                path.addLine(to: CGPoint(x: lower.upperBound, y: floor - 2))
                path.addCurve(
                    to: CGPoint(x: upper.upperBound, y: bar + 2),
                    control1: CGPoint(x: lower.upperBound, y: middle),
                    control2: CGPoint(x: upper.upperBound, y: middle))
                path.closeSubpath()
            }
        }

        var body: some View {
            Canvas { [values, linked, hasTargets, selected, ink, track, plain] context, size in
                let count = values.values.count / 2
                let upper = Self.edges((0..<count).map { values.values[$0 * 2] }, in: size.width)
                let lower = Self.edges((0..<count).map { values.values[$0 * 2 + 1] }, in: size.width)
                let floor = size.height - Self.bar
                for index in 0..<count where linked[index] {
                    let ribbon = Self.ribbon(from: upper[index], to: lower[index], floor: floor)
                    let strength = NativeAllocationShare.strength(index) * (selected == index ? 0.5 : 0.2)
                    context.fill(ribbon, with: .color(ink.opacity(selected ?? index == index ? strength : track)))
                }
                for (edges, top) in [(lower, floor), (upper, CGFloat.zero)].suffix(hasTargets ? 2 : 1) {
                    let whole = CGRect(x: 0, y: top, width: size.width, height: Self.bar)
                    let used = edges.last(where: { !$0.isEmpty })?.upperBound ?? 0
                    if used < size.width - 1 {
                        context.stroke(
                            Path(roundedRect: whole.insetBy(dx: 1, dy: 1), cornerRadius: Self.bar / 2),
                            with: .color(
                                ink.opacity(plain ? NativeChartStyle.outlineOpacity : NativeChartStyle.guideOpacity)),
                            style: .init(lineWidth: NativeChartStyle.ruleWidth, dash: NativeChartStyle.dash))
                    }
                    var strip = context
                    strip.clip(to: Path(roundedRect: whole, cornerRadius: Self.bar / 2))
                    for (index, edge) in edges.enumerated() where !edge.isEmpty {
                        let dim = selected ?? index == index ? 1 : plain ? 0.5 : NativeChartStyle.dimOpacity
                        strip.fill(
                            Path(
                                roundedRect: CGRect(
                                    x: edge.lowerBound, y: top, width: edge.upperBound - edge.lowerBound,
                                    height: Self.bar),
                                cornerRadius: min(Lumen.barRadius, (edge.upperBound - edge.lowerBound) / 2)),
                            with: .color(ink.opacity(NativeAllocationShare.strength(index) * dim)))
                    }
                }
            }
        }
    }
#endif
