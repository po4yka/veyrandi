#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct LumenTileTrendLine: View {
        let values: [Double?]
        let current: Int?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.lumenTileGrowth) private var growth

        private static let ring: CGFloat = 2

        private var colors: OverviewColors { .init(palette: palette) }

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
            .padding(.vertical, 8)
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
                        .padding(Self.ring).background(tint.opacity(0.24), in: .circle)
                        .position(point)
                }
            }
        }
    }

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
