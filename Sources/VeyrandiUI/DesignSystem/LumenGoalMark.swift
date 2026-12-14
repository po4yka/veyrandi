#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    extension LumenGoalShape {
        var height: CGFloat { CGFloat(count - 1) * pitch + LumenThreadPaint.line }
        var tall: CGFloat { max(height + 2 * over, 2 * target + 2) }
    }

    struct LumenGoalPaint: Equatable, Sendable {
        static let head: CGFloat = 3
        static let body = 0.24
        static let inner = (start: 0.3, end: 0.65)
        static let edge = (start: 0.55, end: 1.0)
        static let glow = 0.3
        static let out = 0.22

        let thread: LumenThreadPaint
        let hidden: Bool
        let glass: Bool

        var colors: [Color] { thread.arc(.neutral) }
        var lit: Color { colors[1] }
        var out: Color { thread.ink.opacity(thread.plain ? thread.dim : Self.out) }
        var guide: Color { thread.ink.opacity(NativeChartStyle.guideOpacity) }
        var glows: Bool { thread.dark && !thread.plain }

        func weight(pitch: CGFloat) -> CGFloat { min(thread.weight(), pitch - 0.9) }

        func fill(_ shape: Path, in context: inout GraphicsContext) {
            if glows {
                var light = context
                light.addFilter(.shadow(color: lit.opacity(0.7), radius: Self.head * 2))
                light.fill(shape, with: .color(lit))
            } else {
                context.fill(shape, with: .color(lit))
            }
        }

        func glow(_ threads: Path, in context: inout GraphicsContext) {
            guard glows else { return }
            var light = context
            light.addFilter(.blur(radius: LumenThreadPaint.glowBlur))
            light.stroke(
                threads, with: .color(lit.opacity(Self.glow)),
                style: StrokeStyle(lineWidth: thread.glowWeight, lineJoin: .round))
        }
    }

    struct LumenGoalStrip {
        let size: CGSize
        let shape: LumenGoalShape

        var start: CGFloat { shape.bleed }
        var center: CGFloat { size.height / 2 }
        var end: CGFloat { size.width - shape.bleed - 2 * shape.target - 1 }
        var length: CGFloat { max(end - start, 1) }
        var lens: CGFloat { start + length * CGFloat(shape.lens) }
        var targetPoint: CGPoint { CGPoint(x: end + shape.target, y: center) }

        private var last: Int { shape.count - 1 }

        func level(_ thread: Int) -> CGFloat {
            center - shape.height / 2 + LumenThreadPaint.line / 2 + CGFloat(thread) * shape.pitch
        }

        func point(_ thread: Int, _ place: Double) -> CGPoint {
            let rest = Double(level(thread))
            let height = LumenGoalMath.level(rest, center: Double(center), place: place, lens: shape.lens)
            return CGPoint(x: start + length * CGFloat(place), y: CGFloat(height))
        }

        func line(_ thread: Int, from start: Double, to end: Double) -> Path {
            var path = Path()
            path.move(to: point(thread, start))
            if start < shape.lens, end > shape.lens {
                path.addLine(to: point(thread, shape.lens))
            }
            path.addLine(to: point(thread, end))
            return path
        }

        func bundle(_ threads: some Sequence<Int>, from start: Double, to end: Double) -> Path {
            var path = Path()
            for thread in threads { path.addPath(line(thread, from: start, to: end)) }
            return path
        }

        func body(to place: Double) -> Path {
            var path = line(0, from: 0, to: place)
            path.addLine(to: point(last, place))
            if place > shape.lens {
                path.addLine(to: point(last, shape.lens))
            }
            path.addLine(to: point(last, 0))
            path.closeSubpath()
            return path
        }

        func draw(share: Double, full: Bool?, paint: LumenGoalPaint, in context: inout GraphicsContext) {
            let lit = paint.hidden ? 0 : min(max(share, 0), 1)
            let style = StrokeStyle(lineWidth: paint.weight(pitch: shape.pitch), lineJoin: .round)
            if lit < 1 {
                context.stroke(bundle(0...last, from: lit, to: 1), with: .color(paint.out), style: style)
            }
            if lit > 0 {
                let front = CGPoint(x: start + length * CGFloat(lit), y: 0)
                func along(_ range: (start: Double, end: Double)) -> GraphicsContext.Shading {
                    guard !paint.thread.plain else { return .color(paint.lit) }
                    let colors = [paint.colors[0].opacity(range.start), paint.colors[1].opacity(range.end)]
                    return .linearGradient(
                        Gradient(colors: colors), startPoint: CGPoint(x: start, y: 0), endPoint: front)
                }
                paint.glow(bundle(0...last, from: 0, to: lit), in: &context)
                if !paint.thread.plain {
                    context.fill(body(to: lit), with: along((LumenGoalPaint.body / 2, LumenGoalPaint.body)))
                }
                context.stroke(bundle(1..<last, from: 0, to: lit), with: along(LumenGoalPaint.inner), style: style)
                context.stroke(bundle([0, last], from: 0, to: lit), with: along(LumenGoalPaint.edge), style: style)
                if lit < 1 { drawHead(at: lit, paint: paint, in: &context) }
            }
            drawLens(paint: paint, in: &context)
            drawTarget(reached: !paint.hidden && (full ?? (lit >= 1)), paint: paint, in: &context)
        }

        private func drawHead(at place: Double, paint: LumenGoalPaint, in context: inout GraphicsContext) {
            let side = LumenGoalPaint.head
            let (top, foot) = (point(0, place), point(last, place))
            let bar = Path(
                roundedRect: CGRect(
                    x: top.x - side / 2, y: top.y - side / 2, width: side, height: foot.y - top.y + side),
                cornerRadius: side / 2)
            paint.fill(bar, in: &context)
        }

        private func drawLens(paint: LumenGoalPaint, in context: inout GraphicsContext) {
            let (top, foot) = (level(0) - shape.over, level(last) + shape.over)
            var entry = Path()
            entry.move(to: CGPoint(x: lens, y: top))
            entry.addQuadCurve(to: CGPoint(x: lens, y: foot), control: CGPoint(x: lens - shape.bulge, y: center))
            var glass = entry
            glass.addQuadCurve(to: CGPoint(x: lens, y: top), control: CGPoint(x: lens + shape.bulge, y: center))
            glass.closeSubpath()
            guard paint.glass else {
                context.stroke(glass, with: .color(paint.guide), lineWidth: paint.thread.plain ? 2 : 1)
                return
            }
            context.fill(glass, with: .color(.white.opacity(paint.thread.dark ? 0.1 : 0.4)))
            context.stroke(entry, with: .color(.white.opacity(paint.thread.dark ? 0.5 : 0.9)), lineWidth: 1)
        }

        private func drawTarget(reached: Bool, paint: LumenGoalPaint, in context: inout GraphicsContext) {
            let radius = reached ? shape.target + 1 : shape.target - 1
            let mark = Path(
                ellipseIn: CGRect(
                    x: targetPoint.x - radius, y: targetPoint.y - radius, width: radius * 2, height: radius * 2))
            if reached {
                paint.fill(mark, in: &context)
            } else {
                context.stroke(mark, with: .color(paint.hidden ? paint.out : paint.guide), lineWidth: 2)
            }
        }
    }

    struct LumenGoalMark: View, Animatable {
        let shape: LumenGoalShape
        var share: Double
        var growth = 1.0
        var closing = 0.0
        var full: Bool?
        var hidden = false
        var film: LumenGoalFilm?
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
        @Environment(\.layoutDirection) private var direction
        @ScaledMetric(relativeTo: .body) private var line = LumenThreadPaint.line

        var animatableData: AnimatablePair<Double, AnimatablePair<Double, Double>> {
            get { AnimatablePair(share, AnimatablePair(growth, closing)) }
            set {
                share = newValue.first
                growth = newValue.second.first
                closing = newValue.second.second
            }
        }

        private var paint: LumenGoalPaint {
            let plain = contrast == .increased
            return LumenGoalPaint(
                thread: LumenThreadPaint(
                    tint: Lumen.tint(palette), dark: colorScheme == .dark, plain: plain, line: line),
                hidden: hidden, glass: !plain && !reduceTransparency)
        }

        var body: some View {
            let paint = self.paint
            Canvas { [shape, share, growth, closing, full] context, size in
                let strip = LumenGoalStrip(size: size, shape: shape)
                let rest = LumenGoalMath.rest(fraction: share, length: Double(strip.length), gap: shape.gap)
                strip.draw(
                    share: LumenGoalMath.lit(rest: rest, closing: closing, growth: growth), full: full, paint: paint,
                    in: &context)
            }
            .modifier(film ?? LumenGoalFilm(wave: 0, origin: .zero, reach: 0, edge: false))
            .padding(-shape.bleed)
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
        }
    }
#endif
