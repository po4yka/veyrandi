#if os(iOS)
    import SwiftUI

    /// A compact trend line of a tile (DESIGN.md section 5 and section 9, D9). `values` are geometry hints; `nil`
    /// breaks the line. The earlier periods are the neutral color; the line into the current period is the palette
    /// tint, heavier, and ends with a tinted dot in a clear ring inside a soft halo. A soft tint wash under
    /// the line gives the trend its weight. A dashed rule at the level of the first value shows the start, so the
    /// distance from the line to the rule is the change since then. The line draws in from the leading edge when
    /// the tile first shows. With every value missing, or for hidden amounts, the chart draws a 3 pt neutral track
    /// only.
    struct LumenTileTrendLine: View {
        let values: [Double?]
        /// The index of the first point in the current period, or `nil` when no point is current.
        let current: Int?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.lumenTileGrowth) private var growth

        /// The clear ring around the end dot: the surface of the card shows in it.
        private static let ring: CGFloat = 2

        private var colors: OverviewColors { .init(palette: palette) }

        /// The values on a 0...1 scale, 1 at the top. A flat series sits in the middle.
        private var levels: [Double?] {
            let present = values.compactMap(\.self)
            guard let low = present.min(), let high = present.max() else { return values.map { _ in nil } }
            return values.map { value in value.map { high > low ? ($0 - low) / (high - low) : 0.5 } }
        }

        var body: some View {
            let levels = levels
            let tint = Lumen.tint(palette)
            ZStack {
                if hidden || levels.allSatisfy({ $0 == nil }) {
                    Capsule().fill(colors.ink.opacity(NativeChartStyle.trackOpacity(scheme))).frame(height: 3)
                } else {
                    let split = current.map { max(0, $0 - 1) } ?? levels.count - 1
                    if let start = levels.compactMap(\.self).first, Set(levels.compactMap(\.self)).count > 1 {
                        LumenTrendStartRule(level: start)
                            .stroke(
                                colors.neutral.opacity(0.6),
                                style: .init(lineWidth: NativeChartStyle.ruleWidth, dash: NativeChartStyle.dash))
                    }
                    LumenTrendShape(levels: levels, range: 0...max(0, levels.count - 1), area: true)
                        .fill(
                            LinearGradient(
                                colors: [tint.opacity(scheme == .dark ? 0.28 : 0.18), tint.opacity(0)],
                                startPoint: .top, endPoint: .bottom))
                    LumenTrendShape(levels: levels, range: 0...split)
                        .stroke(
                            colors.neutral,
                            style: .init(
                                lineWidth: NativeChartStyle.earlierLineWidth, lineCap: .round, lineJoin: .round))
                    if current != nil {
                        LumenTrendShape(levels: levels, range: split...(levels.count - 1))
                            .stroke(
                                tint,
                                style: .init(
                                    lineWidth: NativeChartStyle.currentLineWidth, lineCap: .round, lineJoin: .round))
                    }
                    endDot(levels: levels, tint: current == nil ? colors.neutral : tint)
                }
            }
            // The dot keeps clear of the edge of the frame.
            .padding(.vertical, 8)
            // The ring of the end dot cuts this layer only, not the card under it.
            .compositingGroup()
            .mask {
                Rectangle().padding(-8).scaleEffect(x: hidden ? 1 : growth, anchor: .leading)
            }
            .animation(reduceMotion ? nil : Motion.settle(Motion.lumenDuration), value: growth)
        }

        private func endDot(levels: [Double?], tint: Color) -> some View {
            GeometryReader { geometry in
                if let last = levels.indices.last, let level = levels[last] {
                    let point = LumenTrendShape.point(
                        last, level: level, count: levels.count, in: geometry.frame(in: .local))
                    Circle().fill(tint)
                        .frame(width: NativeChartStyle.endDotDiameter, height: NativeChartStyle.endDotDiameter)
                        .padding(Self.ring).background { Circle().blendMode(.destinationOut) }
                        // The halo marks the point of today; it stays inside the 8 pt margin of the chart.
                        .padding(Self.ring).background(tint.opacity(0.24), in: .circle)
                        .position(point)
                }
            }
        }
    }

    /// A horizontal rule at one level of the trend scale.
    struct LumenTrendStartRule: Shape {
        let level: Double

        func path(in rect: CGRect) -> Path {
            let height = rect.minY + rect.height * CGFloat(1 - level)
            var path = Path()
            path.move(to: CGPoint(x: rect.minX, y: height))
            path.addLine(to: CGPoint(x: rect.maxX, y: height))
            return path
        }
    }

    /// The line, or the area under it, through the levels in `range`. A missing level starts a new run.
    struct LumenTrendShape: Shape {
        let levels: [Double?]
        let range: ClosedRange<Int>
        var area = false

        static func point(_ index: Int, level: Double, count: Int, in rect: CGRect) -> CGPoint {
            let across = count > 1 ? rect.minX + rect.width * CGFloat(index) / CGFloat(count - 1) : rect.midX
            return CGPoint(x: across, y: rect.minY + rect.height * CGFloat(1 - level))
        }

        func path(in rect: CGRect) -> Path {
            var path = Path()
            var run: [CGPoint] = []
            func close() {
                defer { run = [] }
                guard let first = run.first, let last = run.last else { return }
                if area {
                    guard run.count > 1 else { return }
                    path.move(to: CGPoint(x: first.x, y: rect.maxY))
                    run.forEach { path.addLine(to: $0) }
                    path.addLine(to: CGPoint(x: last.x, y: rect.maxY))
                    path.closeSubpath()
                } else {
                    path.move(to: first)
                    run.dropFirst().forEach { path.addLine(to: $0) }
                }
            }
            for index in range where levels.indices.contains(index) {
                if let level = levels[index] {
                    run.append(Self.point(index, level: level, count: levels.count, in: rect))
                } else {
                    close()
                }
            }
            close()
            return path
        }
    }
#endif
