#if os(iOS)
    import Accessibility
    import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeIndependencePlot: View, Animatable {
        var scene: NativeIndependenceScene
        let target: String?
        let ink: NativeIndependenceInk
        let locale: Locale
        @Environment(\.layoutDirection) private var direction
        @ScaledMetric(relativeTo: .caption2) private var axis: CGFloat = 20

        private static let height: CGFloat = 128

        var animatableData: NativeIndependenceScene.AnimatableData {
            get { scene.animatableData }
            set { scene.animatableData = newValue }
        }

        var body: some View {
            let frame = NativeIndependenceFrame(height: Self.height + axis, width: 1, axis: axis)
            let gap = scene.raised - scene.target
            let edge = scene.target + gap * (1 - Motion.phase(gap, in: 0.1...0.22)) * (1 - scene.passed)
            let line = frame.point(0, edge).y
            Canvas { [scene, ink, locale, direction, axis] context, size in
                let frame = NativeIndependenceFrame(
                    height: size.height, width: size.width - Lumen.pageMargin, axis: axis,
                    mirrored: direction == .rightToLeft)
                NativeIndependenceDrawing(scene: scene, ink: ink, frame: frame, locale: locale).draw(in: &context)
            }
            .overlay(alignment: .topLeading) {
                if let target {
                    NativeIndependenceTarget(value: target)
                        .visualEffect { [passed = scene.passed] content, label in
                            content.offset(y: passed < 0.5 ? line - label.size.height - 5 : line + 5)
                                .opacity(abs(2 * passed - 1))
                        }
                        .padding(.horizontal, Lumen.pageMargin)
                }
            }
            .frame(height: Self.height + axis)
        }
    }

    struct NativeIndependenceTarget: View {
        let value: String

        var body: some View {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text.shell("Target").foregroundStyle(Lumen.secondaryInk)
                Text(verbatim: value).monospacedDigit()
            }
            .font(Font.allo(.subheadline))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.independence.target")
        }
    }

    struct NativeIndependenceInk {
        let line: Color
        let neutral: Color
        let stripes: ImagePaint?
    }

    struct NativeIndependenceFrame {
        let height: CGFloat
        let width: CGFloat
        let axis: CGFloat
        var mirrored = false

        var floor: CGFloat { height - axis }

        func point(_ place: Double, _ level: Double) -> CGPoint {
            CGPoint(x: across(offset(place)), y: floor * CGFloat(1 - level))
        }

        func offset(_ place: Double) -> CGFloat { Lumen.pageMargin + CGFloat(place) * width }

        func across(_ offset: CGFloat) -> CGFloat { mirrored ? Lumen.pageMargin + width - offset : offset }
    }

    struct NativeIndependenceDrawing {
        let scene: NativeIndependenceScene
        let ink: NativeIndependenceInk
        let frame: NativeIndependenceFrame
        let locale: Locale

        private static let samples = 48
        private static let top = 0.97
        private static let dashed = StrokeStyle(
            lineWidth: NativeChartStyle.earlierLineWidth, lineJoin: .round, dash: NativeChartStyle.dash)
        private static let steps = [1.0, 5, 10, 50, 100, 500, 1_000]

        func draw(in context: inout GraphicsContext) {
            drawAxis(in: &context)
            drawTracks(in: &context)
            var plot = context
            plot.clip(to: Path(CGRect(x: 0, y: 0, width: frame.width + Lumen.pageMargin, height: frame.floor)))
            drawSavings(in: &plot)
            drawCost(in: &plot)
            drawMeetings(in: &context)
        }

        private func level(_ value: Double) -> Path {
            var path = Path()
            path.move(to: frame.point(0, value))
            path.addLine(to: frame.point(1, value))
            return path
        }

        private func path(_ curve: NativeIndependenceCurve, from start: Double, to end: Double) -> Path {
            var path = Path()
            for index in 0...Self.samples {
                let place = start + (end - start) * Double(index) / Double(Self.samples)
                let point = frame.point(place, min(max(curve.level(at: place), -1), 2))
                if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
            return path
        }

        private func drawTracks(in context: inout GraphicsContext) {
            context.stroke(level(scene.target), with: .color(ink.neutral.opacity(1 - scene.aimed)), style: Self.dashed)
            context.stroke(
                path(scene.saved, from: 0, to: 1), with: .color(ink.neutral.opacity(1 - scene.known)),
                style: Self.dashed)
            context.stroke(
                level(scene.target), with: .color(ink.neutral.opacity(scene.aimed)),
                lineWidth: NativeChartStyle.earlierLineWidth)
        }

        private func drawSavings(in context: inout GraphicsContext) {
            guard scene.known > 0 else { return }
            let end = min(scene.meeting ?? 1, 1)
            if end > 0 {
                let line = path(scene.saved, from: 0, to: end)
                var area = line
                area.addLine(to: frame.point(end, 0))
                area.addLine(to: frame.point(0, 0))
                area.closeSubpath()
                var fill = context
                fill.opacity = scene.known
                fill.fill(area, with: .color(ink.line.opacity(NativeChartStyle.plannedBaseOpacity)))
                if let stripes = ink.stripes { fill.fill(area, with: .style(stripes)) }
                fill.stroke(
                    line, with: .color(ink.line),
                    style: StrokeStyle(lineWidth: NativeChartStyle.currentLineWidth, lineJoin: .round))
            }
            let last = min(scene.saved.meeting(Self.top) ?? 1, 1)
            if end < last {
                context.stroke(
                    path(scene.saved, from: end, to: last),
                    with: .color(ink.neutral.mix(with: ink.line, by: scene.passed).opacity(scene.known)),
                    style: StrokeStyle(lineWidth: NativeChartStyle.earlierLineWidth, lineCap: .round, lineJoin: .round))
            }
        }

        private func drawCost(in context: inout GraphicsContext) {
            guard scene.forked > 0 else { return }
            var fork = context
            fork.opacity = scene.forked
            fork.stroke(level(scene.raised), with: .color(ink.neutral), style: Self.dashed)
            fork.stroke(
                path(scene.spent, from: 0, to: min(scene.spentMeeting ?? 1, 1)), with: .color(ink.line),
                style: Self.dashed)
        }

        private func drawMeetings(in context: inout GraphicsContext) {
            if let later = scene.spentMeeting, let first = scene.meeting, first <= 1 {
                var delay = Path()
                delay.move(to: frame.point(first, 0))
                delay.addLine(to: frame.point(min(later, 1), 0))
                context.stroke(
                    delay, with: .color(ink.line.opacity(scene.forked)),
                    style: StrokeStyle(lineWidth: NativeChartStyle.columnWidth, lineCap: .round))
                if later <= 1 {
                    drawMeeting(later, scene.raised, hollow: true, opacity: scene.forked, in: &context)
                }
            }
            if let first = scene.meeting, first <= 1 {
                drawMeeting(
                    first, max(scene.target, scene.saved.level(at: first)), hollow: false, opacity: scene.known,
                    in: &context)
            }
        }

        private func drawMeeting(
            _ place: Double, _ level: Double, hollow: Bool, opacity: Double, in context: inout GraphicsContext
        ) {
            let center = frame.point(place, level)
            var layer = context
            layer.opacity = opacity
            var guide = Path()
            guide.move(to: center)
            guide.addLine(to: frame.point(place, 0))
            layer.stroke(
                guide, with: .color(ink.line.opacity(NativeChartStyle.guideOpacity * (1 - scene.passed))),
                style: StrokeStyle(
                    lineWidth: NativeChartStyle.ruleWidth, lineCap: .round, dash: NativeChartStyle.guideDash))
            let radius = NativeChartStyle.endDotDiameter / 2 + 1
            let dot = Path(
                ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: 2 * radius, height: 2 * radius))
            layer.stroke(dot, with: .color(Lumen.page), lineWidth: NativeChartStyle.columnWidth)
            layer.fill(dot, with: .color(hollow ? Lumen.page : ink.line))
            layer.stroke(dot, with: .color(ink.line), lineWidth: NativeChartStyle.earlierLineWidth)
        }

        private func drawAxis(in context: inout GraphicsContext) {
            context.stroke(
                level(0), with: .color(ink.neutral.opacity(NativeChartStyle.guideOpacity)),
                lineWidth: NativeChartStyle.ruleWidth)
            guard scene.known > 0 else { return }
            var labels = context
            labels.opacity = scene.known
            let text = Localizer(locale: locale)
            let top = frame.floor + 5
            let now = labels.resolve(label(text("Now")))
            let nowWidth = now.measure(in: CGSize(width: frame.width, height: Self.lineRoom)).width
            labels.draw(
                now, at: CGPoint(x: frame.point(0, 0).x, y: top), anchor: UnitPoint(x: frame.mirrored ? 1 : 0, y: 0))
            for index in Self.steps.indices {
                drawTicks(index, after: frame.offset(0) + nowWidth + 10, top: top, text: text, in: &labels)
            }
        }

        private static let lineRoom: CGFloat = 40

        private func drawTicks(
            _ index: Int, after start: CGFloat, top: CGFloat, text: Localizer, in context: inout GraphicsContext
        ) {
            let step = Self.steps[index]
            let steps = scene.years / step
            guard steps >= 1, steps < 60 else { return }
            let count = Int(steps)
            let widest = context.resolve(label(text.years(count * Int(step))))
            let room = widest.measure(in: CGSize(width: frame.width, height: Self.lineRoom)).width + 12
            let gap = Double(frame.width) * step / scene.years
            let first = context.resolve(label(text.years(Int(step))))
            let lead = first.measure(in: CGSize(width: frame.width, height: Self.lineRoom)).width / 2
            guard gap >= Double(room), frame.offset(step / scene.years) - lead > start else { return }
            let coarser = index + 1 < Self.steps.count ? Self.steps[index + 1] : nil
            for tick in 1...count {
                let years = Double(tick) * step
                if let coarser, years.truncatingRemainder(dividingBy: coarser) == 0 { continue }
                let offset = frame.offset(years / scene.years)
                let resolved = context.resolve(label(text.years(Int(years))))
                let half = resolved.measure(in: CGSize(width: frame.width, height: Self.lineRoom)).width / 2
                guard offset + half < frame.width + Lumen.pageMargin - 6 else { continue }
                context.draw(resolved, at: CGPoint(x: frame.across(offset), y: top), anchor: .top)
            }
        }

        private func label(_ text: String) -> Text {
            Text(verbatim: text).font(Font.allo(.caption2)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
        }
    }

    struct NativeIndependenceDescriptor: AXChartDescriptorRepresentable {
        let scene: NativeIndependenceScene
        let trial: String?
        let currency: Currency
        let locale: Locale

        func makeChartDescriptor() -> AXChartDescriptor {
            let text = Localizer(locale: locale)
            func amount(_ level: Double) -> String? {
                NativeIndependenceText.whole(level * scene.amount, currency: currency, locale: locale)
            }
            let end = min(scene.meeting.flatMap { $0 > 0 ? $0 : nil } ?? 1, 1)
            let later = min(scene.spentMeeting.flatMap { $0 > 0 ? $0 : nil } ?? 1, 1)
            func levels(_ curve: NativeIndependenceCurve, to end: Double) -> [(place: Double, level: Double)] {
                (0...4).map { end * Double($0) / 4 }.map { ($0, curve.level(at: $0)) }
                    .filter { amount($0.level) != nil }
            }
            func points(_ levels: [(place: Double, level: Double)]) -> [AXDataPoint] {
                levels.map { .init(x: $0.place * scene.years, y: $0.level * scene.amount, label: amount($0.level)) }
            }
            let saved = levels(scene.saved, to: end)
            let spent = scene.forked == 0 ? [] : levels(scene.spent, to: later)
            let targets = [scene.target] + (spent.isEmpty ? [] : [scene.raised])
            var series = [
                AXDataSeriesDescriptor(name: text("Current savings"), isContinuous: true, dataPoints: points(saved))
            ]
            if !spent.isEmpty {
                series.append(
                    .init(name: trial ?? text("Try a cost"), isContinuous: true, dataPoints: points(spent)))
            }
            let shown = (saved + spent).map(\.level) + targets
            let years = AXNumericDataAxisDescriptor(
                title: text("Years"), range: 0...((spent.isEmpty ? end : max(end, later)) * scene.years),
                gridlinePositions: []
            ) { $0 > 0 ? text.scenarioYears($0) : text("Now") }
            let amounts = AXNumericDataAxisDescriptor(
                title: text("Amount"), range: ((shown.min() ?? 0) * scene.amount)...((shown.max() ?? 1) * scene.amount),
                gridlinePositions: targets.map { $0 * scene.amount }
            ) { amount($0 / scene.amount) ?? "" }
            return AXChartDescriptor(
                title: text("Financial independence"), summary: nil, xAxis: years, yAxis: amounts, additionalAxes: [],
                series: series)
        }
    }
#endif
