#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct NativeBalanceLevelInk: Equatable {
        let neutral: Color
        let tint: Color
        let ink: Color
        let page: Color
        let plain: Bool
        let dark: Bool

        var guide: Color { ink.opacity(NativeChartStyle.guideOpacity) }
        var track: Color { ink.opacity(plain ? 0.3 : NativeChartStyle.trackOpacity(dark ? .dark : .light)) }
    }

    private struct NativeBalanceLine: View, Animatable {
        let bend: NativeBalanceBend
        let target: Double
        var turn: Double
        let cut: Double?
        let ink: NativeBalanceLevelInk

        var animatableData: Double {
            get { turn }
            set { turn = newValue }
        }

        var body: some View {
            let progress = min(max(1 - (target - turn), 0), 1)
            Canvas { [bend, ink, cut, progress, marker = NativeChartValueMarker.diameter] context, size in
                let plot = NativeBalanceLevelView.area(in: size, marker: marker)
                let points = bend.outline(progress: progress, in: plot)
                guard let first = points.first, let last = points.last else { return }
                if let zero = bend.new.zero {
                    var rule = Path()
                    rule.move(to: CGPoint(x: 0, y: plot.maxY - zero * plot.height))
                    rule.addLine(to: CGPoint(x: size.width, y: plot.maxY - zero * plot.height))
                    context.stroke(rule, with: .color(ink.guide), lineWidth: NativeChartStyle.ruleWidth)
                }
                let line = Path(level: points, radius: NativeBalanceLevelView.softness)
                let current = bend.new.current > 0 ? plot.minX + bend.new.current * plot.width : 0
                let edge = cut.map { plot.minX + $0 * plot.width } ?? size.width
                let extra: CGFloat = ink.plain ? 1 : 0
                let dim = ink.plain ? 0.6 : NativeChartStyle.dimOpacity
                func stroke(_ range: ClosedRange<CGFloat>, _ color: Color, _ width: CGFloat) {
                    for (part, opacity) in [
                        (range.clamped(to: 0...edge), 1), (range.clamped(to: edge...max(edge, size.width)), dim),
                    ] where part.upperBound > part.lowerBound {
                        var layer = context
                        layer.opacity = opacity
                        layer.clip(
                            to: Path(
                                CGRect(
                                    x: part.lowerBound, y: 0, width: part.upperBound - part.lowerBound,
                                    height: size.height)))
                        layer.stroke(
                            line, with: .color(color),
                            style: StrokeStyle(lineWidth: width + extra, lineCap: .round, lineJoin: .round))
                    }
                }
                stroke(0...current, ink.neutral, NativeChartStyle.earlierLineWidth)
                stroke(min(current, size.width)...size.width, ink.tint, NativeChartStyle.currentLineWidth)
                let start = Path(circle: first, diameter: NativeChartStyle.endDotDiameter - 1)
                context.fill(start, with: .color(ink.page))
                context.stroke(
                    start, with: .color(current > 0 ? ink.neutral : ink.tint),
                    lineWidth: NativeChartStyle.earlierLineWidth)
                var end = context
                end.opacity = cut == nil ? 1 : dim
                end.fill(Path(circle: last, diameter: NativeChartStyle.endDotDiameter), with: .color(ink.tint))
            }
        }
    }

    struct NativeBalanceLevelView: View {
        nonisolated static let softness: CGFloat = 6

        let plot: NativeBalanceHistoryPlot?
        let old: NativeBalanceLevel?
        let turn: Int
        let confirmed: Int
        @Binding var selection: Int?
        @State private var spokenDay: Int?
        @GestureState private var held: Double?
        @ScaledMetric(relativeTo: .caption) private var height: CGFloat = 112
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        nonisolated static func area(in size: CGSize, marker: CGFloat) -> CGRect {
            CGRect(origin: .zero, size: size)
                .insetBy(dx: NativeChartStyle.endDotDiameter / 2, dy: marker / 2)
        }

        private var ink: NativeBalanceLevelInk {
            let colors = OverviewColors(palette: palette)
            return NativeBalanceLevelInk(
                neutral: colors.neutral, tint: Lumen.tint(palette), ink: colors.ink, page: Lumen.card,
                plain: contrast == .increased, dark: colorScheme == .dark)
        }

        var body: some View {
            GeometryReader { geometry in
                let area = Self.area(in: geometry.size, marker: NativeChartValueMarker.diameter)
                ZStack {
                    if hidden {
                        ink.track.frame(height: NativeChartStyle.earlierLineWidth)
                            .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
                    } else if let plot {
                        NativeBalanceLine(
                            bend: .init(from: old ?? plot.level, to: plot.level), target: Double(turn),
                            turn: Double(turn), cut: selection.map { plot.level.place(of: $0) }, ink: ink
                        )
                        .id(reduceMotion ? turn : 0)
                        .transition(.opacity)
                        ring.position(x: area.maxX, y: y(of: plot.level.days - 1, plot.level, in: area))
                        marker(plot.level, in: area)
                    }
                }
                .animation(reduceMotion || hidden ? nil : Motion.fade, value: hidden)
                .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
                .environment(\.layoutDirection, .leftToRight)
                .contentShape(.rect)
                .gesture(tap(in: area).exclusively(before: scrub(in: area)))
            }
            .frame(height: min(max(height, 96), 180))
            .nativeScrubHaptic(selection)
            .onChange(of: held) { select(held) }
            .onChange(of: plot) {
                spokenDay = nil
                selection = nil
            }
            .accessibilityElement()
            .accessibilityHidden(plot == nil && !hidden)
            .accessibilityLabel(Text.shell("Balance history"))
            .accessibilityValue(Text(verbatim: spoken))
            .accessibilityAdjustableAction { step($0) }
            .accessibilityChartDescriptor(
                NativeTrendDescriptor(
                    points: hidden ? [] : plot?.points ?? [], title: Localizer(locale: locale)("Balance history"),
                    locale: locale)
            )
            .accessibilityIdentifier("native.chart.balanceHistory.plot")
        }

        private func y(of day: Int, _ level: NativeBalanceLevel, in area: CGRect) -> CGFloat {
            area.maxY - level.height(on: day) * area.height
        }

        private var ring: some View {
            Circle().stroke(Lumen.tint(palette), lineWidth: NativeChartStyle.earlierLineWidth)
                .frame(width: NativeChartValueMarker.diameter, height: NativeChartValueMarker.diameter)
                .keyframeAnimator(initialValue: 1.0, trigger: confirmed) { view, growth in
                    view.scaleEffect(0.3 + 0.7 * growth).opacity(1 - growth)
                } keyframes: { _ in
                    MoveKeyframe(0)
                    CubicKeyframe(1, duration: Motion.seconds(Motion.long))
                }
                .allowsHitTesting(false)
        }

        @ViewBuilder private func marker(_ level: NativeBalanceLevel, in area: CGRect) -> some View {
            let shown = selection.map {
                CGPoint(x: area.minX + level.place(of: $0) * area.width, y: y(of: $0, level, in: area))
            }
            ZStack {
                if let shown {
                    Path { path in
                        path.move(to: shown)
                        path.addLine(to: CGPoint(x: shown.x, y: area.maxY + area.minY))
                    }
                    .stroke(
                        ink.neutral,
                        style: StrokeStyle(
                            lineWidth: NativeChartStyle.ruleWidth, lineCap: .round, dash: NativeChartStyle.guideDash))
                    NativeChartValueMarker().position(shown)
                        .transition(
                            reduceMotion ? .opacity : .scale(scale: Motion.menuFrom).combined(with: .opacity))
                }
            }
            .animation(Motion.settle(reduceMotion ? Motion.reduced : Motion.fast), value: shown == nil)
            .allowsHitTesting(false)
        }

        private func place(of touch: CGPoint, in area: CGRect) -> Double? {
            guard area.width > 0 else { return nil }
            let part = min(max((touch.x - area.minX) / area.width, 0), 1)
            return direction == .rightToLeft ? 1 - part : part
        }

        private func tap(in area: CGRect) -> some Gesture {
            SpatialTapGesture().onEnded { tap in
                select(selection == nil ? place(of: tap.location, in: area) : nil)
            }
        }

        private func scrub(in area: CGRect) -> some Gesture {
            LongPressGesture(minimumDuration: 0.25)
                .sequenced(before: DragGesture(minimumDistance: 0))
                .updating($held) { value, state, _ in
                    if case .second(true, let drag?) = value { state = place(of: drag.location, in: area) }
                }
        }

        private func select(_ place: Double?) {
            let day = hidden ? nil : place.flatMap { plot?.level.day(at: $0) }
            if day != selection { selection = day }
        }

        private var spoken: String {
            guard !hidden else { return Localizer(locale: locale)("Amounts are hidden") }
            guard let plot else { return "" }
            guard let spokenDay, plot.points.indices.contains(spokenDay) else {
                return NativeBalanceHistoryText.caption(plot.history, showsTime: plot.showsTime, locale: locale)
            }
            let point = plot.points[spokenDay]
            return NativeNetWorthHistoryText.date(point.day, locale: locale) + ", " + point.spoken
        }

        private func step(_ way: AccessibilityAdjustmentDirection) {
            guard !hidden, let level = plot?.level else { return }
            let stops = Set([0, level.days - 1] + level.steps.dropFirst().map { level.day(at: $0.place) }).sorted()
            let now = spokenDay ?? level.days - 1
            spokenDay =
                way == .increment ? stops.first { $0 > now } ?? spokenDay : stops.last { $0 < now } ?? spokenDay
        }
    }

    extension Path {
        fileprivate init(circle center: CGPoint, diameter: CGFloat) {
            self.init(
                ellipseIn: CGRect(
                    x: center.x - diameter / 2, y: center.y - diameter / 2, width: diameter, height: diameter))
        }

        fileprivate init(level points: [CGPoint], radius: CGFloat) {
            self.init()
            guard let first = points.first, let last = points.last else { return }
            move(to: first)
            for index in points.indices.dropFirst().dropLast() {
                let (before, corner, after) = (points[index - 1], points[index], points[index + 1])
                let room = min(
                    hypot(corner.x - before.x, corner.y - before.y), hypot(after.x - corner.x, after.y - corner.y))
                addArc(tangent1End: corner, tangent2End: after, radius: min(radius, room / 2))
            }
            addLine(to: last)
        }
    }
#endif
