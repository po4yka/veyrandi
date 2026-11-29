#if os(iOS) && DEBUG
    import SwiftUI

    enum LumenLabGoalBuild: String, CaseIterable, Identifiable, Sendable {
        case focus
        case gate
        case orbit
        case lens
        case before

        var id: String { rawValue }

        var title: String {
            switch self {
            case .focus: "Focus"
            case .gate: "Gate"
            case .orbit: "Orbit"
            case .lens: "Lens"
            case .before: "Before"
            }
        }

        var isStrip: Bool { self == .focus || self == .gate }
    }

    struct LumenLabGoalPaint {
        static let thread: CGFloat = 1.4
        static let head: CGFloat = 3
        static let body = 0.24
        static let inner = (start: 0.3, end: 0.65)
        static let edge = (start: 0.55, end: 1.0)
        static let glow = 0.3
        static let plainGain: CGFloat = 0.6

        let colors: [Color]
        let ink: Color
        let dark: Bool
        let plain: Bool
        let hidden: Bool
        let glass: Bool

        var weight: CGFloat { Self.thread + (plain ? Self.plainGain : 0) }

        func weight(pitch: CGFloat) -> CGFloat { min(weight, pitch - 0.9) }
        var out: Color { ink.opacity(LumenLabThread.out) }
        var guide: Color { ink.opacity(NativeChartStyle.guideOpacity) }
        var lit: Color { colors[1] }
        var glows: Bool { dark && !plain }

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
            light.addFilter(.blur(radius: 7))
            light.stroke(
                threads, with: .color(lit.opacity(Self.glow)),
                style: StrokeStyle(lineWidth: weight * 2.6, lineJoin: .round))
        }
    }

    enum LumenLabGoalDraw {
        static let side: CGFloat = 96
        static let bleed: CGFloat = 16
        static let lineWidth: CGFloat = 2.5
        static let headSize: CGFloat = 6.5
        static let lens: CGFloat = 76
        static let lensField: CGFloat = 0.3
        static let orbitThreads = 7
        static let orbitPitch: CGFloat = 2.3
        static let orbitOuter: CGFloat = side / 2 - 2.2
        static let orbitTrim: CGFloat = 10
        static let orbitSeam = 0.9
        static let orbitStart = 0.5

        static func closure(_ build: LumenLabGoalBuild) -> CGFloat {
            build == .orbit ? orbitOuter - CGFloat(orbitThreads - 1) * orbitPitch / 2 : (side - headSize) / 2
        }

        static func rest(_ build: LumenLabGoalBuild, fraction: Double) -> Double {
            let width = build == .orbit ? orbitTrim : headSize
            return OverviewChartGeometry.progressRingTrim(
                fraction: fraction, diameter: Double(closure(build) * 2), lineWidth: Double(width))
        }

        static func draw(
            _ build: LumenLabGoalBuild, share: Double, paint: LumenLabGoalPaint, in context: inout GraphicsContext,
            size: CGSize
        ) {
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            if build == .orbit {
                orbit(share: share, paint: paint, center: center, in: &context)
            } else {
                line(share: share, paint: paint, center: center, in: &context)
            }
        }

        static func circle(_ center: CGPoint, _ radius: CGFloat) -> Path {
            Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
        }

        private static func point(_ center: CGPoint, _ radius: CGFloat, _ turn: Double) -> CGPoint {
            let angle = (turn - 0.25) * 2 * Double.pi
            return CGPoint(x: center.x + radius * CGFloat(cos(angle)), y: center.y + radius * CGFloat(sin(angle)))
        }

        private static func sweep(_ center: CGPoint, _ radius: CGFloat, from start: Double, to end: Double) -> Path {
            var path = Path()
            path.addArc(
                center: center, radius: radius, startAngle: .degrees(-90 + 360 * start),
                endAngle: .degrees(-90 + 360 * end), clockwise: false)
            return path
        }

        private static func line(
            share: Double, paint: LumenLabGoalPaint, center: CGPoint, in context: inout GraphicsContext
        ) {
            let radius = (side - headSize) / 2
            let width = lineWidth + (paint.plain ? LumenLabGoalPaint.plainGain : 0)
            context.stroke(circle(center, radius), with: .color(paint.out), lineWidth: width)
            guard share > 0, !paint.hidden else { return }
            context.stroke(
                sweep(center, radius, from: 0, to: share), with: .color(paint.lit),
                style: StrokeStyle(lineWidth: width, lineCap: .round))
            if share < 1 { paint.fill(circle(point(center, radius, share), headSize / 2), in: &context) }
        }

        private static func orbit(
            share: Double, paint: LumenLabGoalPaint, center: CGPoint, in context: inout GraphicsContext
        ) {
            let radii = (0..<orbitThreads).map { orbitOuter - CGFloat($0) * orbitPitch }
            let lit = paint.hidden ? 0 : min(max(share, 0), 1)
            let style = StrokeStyle(lineWidth: paint.weight(pitch: orbitPitch))
            if lit < 1 {
                var tracks = Path()
                for radius in radii { tracks.addPath(sweep(center, radius, from: lit, to: 1)) }
                context.stroke(tracks, with: .color(paint.out), style: style)
            }
            guard lit > 0, let outer = radii.first, let last = radii.last else { return }
            var inner = Path()
            var edge = Path()
            for radius in radii {
                let arc = sweep(center, radius, from: 0, to: lit)
                if radius == outer || radius == last { edge.addPath(arc) } else { inner.addPath(arc) }
            }
            var all = inner
            all.addPath(edge)
            paint.glow(all, in: &context)
            func around(_ range: (start: Double, end: Double)) -> GraphicsContext.Shading {
                guard !paint.plain else { return .color(paint.lit) }
                let near = min(max((lit - orbitSeam) / (1 - orbitSeam), 0), 1)
                let start = range.start + (range.end - range.start) * max(orbitStart, near)
                let stops: [Gradient.Stop] = [
                    .init(color: paint.colors[0].mix(with: paint.colors[1], by: near).opacity(start), location: 0),
                    .init(color: paint.colors[1].opacity(range.end), location: lit),
                    .init(color: paint.colors[1].opacity(range.end), location: 1),
                ]
                return .conicGradient(Gradient(stops: stops), center: center, angle: .degrees(-90))
            }
            if !paint.plain {
                var body = sweep(center, outer, from: 0, to: lit)
                body.addArc(
                    center: center, radius: last, startAngle: .degrees(-90 + 360 * lit), endAngle: .degrees(-90),
                    clockwise: true)
                body.closeSubpath()
                context.fill(body, with: around((LumenLabGoalPaint.body / 2, LumenLabGoalPaint.body)))
            }
            context.stroke(inner, with: around(LumenLabGoalPaint.inner), style: style)
            context.stroke(edge, with: around(LumenLabGoalPaint.edge), style: style)
            guard lit < 1 else { return }
            var head = Path()
            head.move(to: point(center, last, lit))
            head.addLine(to: point(center, outer, lit))
            paint.fill(
                head.strokedPath(StrokeStyle(lineWidth: LumenLabGoalPaint.head, lineCap: .round)), in: &context)
        }
    }

    struct LumenLabGoalLens: View {
        let mood: LumenMood
        let gain: Double
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.displayScale) private var displayScale

        private static let seed = CGPoint(x: 11, y: 7)

        var body: some View {
            let boost = colorScheme == .dark ? 1.2 : 1.6
            let stops = zip(mood.stops, mood.limits(colorScheme)).map { $0.opacity(min($1 * boost, 1)) }
            let field = LumenLabGoalDraw.lens / LumenLabGoalDraw.lensField
            Rectangle().fill(.white)
                .colorEffect(
                    NativeShaderLibrary.library.lumenAurora(
                        .float(0.0), .color(stops[0]), .color(stops[1]), .color(stops[2]), .float2(Self.seed),
                        .float(0.0), .float(100_000.0), .float(1.0), .float(1.0), .float(displayScale))
                )
                .frame(width: field, height: field)
                .scaleEffect(LumenLabGoalDraw.lensField)
                .frame(width: LumenLabGoalDraw.lens, height: LumenLabGoalDraw.lens)
                .clipShape(.circle)
                .opacity(min(max(gain, 0), 1))
                .accessibilityHidden(true)
        }
    }

    struct LumenLabGoalFilm: ViewModifier {
        let wave: Double
        let origin: CGPoint
        let reach: CGFloat
        let edge: Bool
        let field: Bool
        let mood: LumenMood
        @Environment(\.self) private var environment
        @Environment(\.lumenLight) private var light
        @Environment(\.layoutDirection) private var direction

        func body(content: Content) -> some View {
            let passes = wave > 0 && wave < 1
            var emission = environment
            emission.colorScheme = .dark
            let stops = mood.stops.map { Color($0.resolve(in: emission)) }
            let lean = direction == .rightToLeft ? -light.dx : light.dx
            return
                content
                .colorEffect(
                    NativeShaderLibrary.library.lumenGoalFilm(
                        .float2(origin), .float(LumenLabGoalMath.front(phase: wave, reach: Double(reach))),
                        .float(LumenLabGoalMath.bandWidth), .float2(lean, light.dy), .color(stops[0]),
                        .color(stops[1]), .color(stops[2]), .float(field ? 1 : 0),
                        .float(LumenLabGoalMath.strength(phase: wave)), .float(edge ? 1 : 0)),
                    isEnabled: passes
                )
                .opacity(edge && !passes ? 0 : 1)
        }
    }
#endif
