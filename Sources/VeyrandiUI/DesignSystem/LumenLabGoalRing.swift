#if os(iOS) && DEBUG
    import SwiftUI

    enum LumenLabGoalBuild: String, CaseIterable, Identifiable, Sendable {
        case before
        case arc
        case rays
        case lens

        var id: String { rawValue }

        var title: String {
            switch self {
            case .before: "Before"
            case .arc: "Arc"
            case .rays: "Rays"
            case .lens: "Lens"
            }
        }
    }

    struct LumenLabGoalPaint {
        let tint: Color
        let ink: Color
        let dark: Bool
        let plain: Bool
        let hidden: Bool

        var track: Color { ink.opacity(NativeChartStyle.trackOpacity(dark ? .dark : .light)) }
        var out: Color { ink.opacity(LumenLabThread.out) }
        var glows: Bool { dark && !plain }
    }

    enum LumenLabGoalDraw {
        static let side: CGFloat = 96
        static let bleed: CGFloat = 16
        static let closure: CGFloat = 43
        static let arcWidth: CGFloat = 10
        static let lineWidth: CGFloat = 2.5
        static let thread: CGFloat = 1.4
        static let rayHeadGain: CGFloat = 0.6
        static let headSize: CGFloat = 6.5
        static let rayLength: CGFloat = 11
        static let rayHead: CGFloat = 4
        static let lens: CGFloat = 76
        static let lensField: CGFloat = 0.3
        static let plainGain: CGFloat = 0.6

        static func rest(_ build: LumenLabGoalBuild, fraction: Double) -> Double {
            switch build {
            case .rays:
                Double(LumenLabGoalMath.lit(fraction: fraction)) / Double(LumenLabGoalMath.rays)
            case .lens:
                OverviewChartGeometry.progressRingTrim(
                    fraction: fraction, diameter: Double(side - headSize), lineWidth: Double(headSize))
            case .before, .arc:
                OverviewChartGeometry.progressRingTrim(
                    fraction: fraction, diameter: Double(side - arcWidth), lineWidth: Double(arcWidth))
            }
        }

        static func draw(
            _ build: LumenLabGoalBuild, share: Double, paint: LumenLabGoalPaint, in context: inout GraphicsContext,
            size: CGSize
        ) {
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            switch build {
            case .rays: rays(share: share, paint: paint, center: center, in: &context)
            case .lens: line(share: share, paint: paint, center: center, in: &context)
            case .before, .arc: arc(share: share, paint: paint, center: center, in: &context)
            }
        }

        private static func point(_ center: CGPoint, _ radius: CGFloat, _ turn: Double) -> CGPoint {
            let angle = (turn - 0.25) * 2 * Double.pi
            return CGPoint(x: center.x + radius * CGFloat(cos(angle)), y: center.y + radius * CGFloat(sin(angle)))
        }

        private static func circle(_ center: CGPoint, _ radius: CGFloat) -> Path {
            Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
        }

        private static func sweep(_ center: CGPoint, _ radius: CGFloat, to share: Double) -> Path {
            var path = Path()
            path.addArc(
                center: center, radius: radius, startAngle: .degrees(-90), endAngle: .degrees(-90 + 360 * share),
                clockwise: false)
            return path
        }

        private static func head(
            at point: CGPoint, diameter: CGFloat, solid: Bool, paint: LumenLabGoalPaint,
            in context: inout GraphicsContext
        ) {
            let dot = circle(point, diameter / 2)
            if paint.glows {
                var glow = context
                glow.addFilter(.shadow(color: paint.tint.opacity(0.7), radius: diameter))
                glow.fill(dot, with: .color(paint.tint))
            } else if solid {
                context.fill(dot, with: .color(paint.tint))
            }
        }

        private static func arc(
            share: Double, paint: LumenLabGoalPaint, center: CGPoint, in context: inout GraphicsContext
        ) {
            let radius = (side - arcWidth) / 2
            context.stroke(circle(center, radius), with: .color(paint.track), lineWidth: arcWidth)
            guard share > 0, !paint.hidden else { return }
            let fades = share < 1 && !paint.plain
            let stops: [Gradient.Stop] = [
                .init(color: paint.tint.opacity(0.5), location: 0), .init(color: paint.tint, location: share),
                .init(color: paint.tint.opacity(0.5), location: 1),
            ]
            let shading: GraphicsContext.Shading =
                fades
                ? .conicGradient(Gradient(stops: stops), center: center, angle: .degrees(-90)) : .color(paint.tint)
            context.stroke(
                sweep(center, radius, to: share), with: shading,
                style: StrokeStyle(lineWidth: arcWidth, lineCap: .round)
            )
            if share < 1 {
                head(at: point(center, radius, share), diameter: arcWidth, solid: false, paint: paint, in: &context)
            }
        }

        private static func rays(
            share: Double, paint: LumenLabGoalPaint, center: CGPoint, in context: inout GraphicsContext
        ) {
            let count = LumenLabGoalMath.rays
            let lit = paint.hidden ? 0 : share * Double(count)
            let last = Int(lit.rounded(.up)) - 1
            let outer = side / 2 - 1.5
            let width = thread + (paint.plain ? plainGain : 0)
            for index in 0..<count {
                let turn = (Double(index) + 0.5) / Double(count)
                let part = min(max(lit - Double(index), 0), 1)
                let leads = index == last && lit < Double(count)
                var ray = Path()
                ray.move(to: point(center, outer - rayLength - (leads ? rayHead : 0), turn))
                ray.addLine(to: point(center, outer, turn))
                let style = StrokeStyle(lineWidth: width + (leads ? rayHeadGain : 0), lineCap: .round)
                if part < 1 { context.stroke(ray, with: .color(paint.out), style: style) }
                guard part > 0 else { continue }
                if leads, paint.glows {
                    var glow = context
                    glow.addFilter(.shadow(color: paint.tint.opacity(0.7 * part), radius: width * 2.6))
                    glow.stroke(ray, with: .color(paint.tint.opacity(part)), style: style)
                } else {
                    context.stroke(ray, with: .color(paint.tint.opacity(part)), style: style)
                }
            }
        }

        private static func line(
            share: Double, paint: LumenLabGoalPaint, center: CGPoint, in context: inout GraphicsContext
        ) {
            let radius = (side - headSize) / 2
            let width = lineWidth + (paint.plain ? plainGain : 0)
            context.stroke(circle(center, radius), with: .color(paint.out), lineWidth: width)
            guard share > 0, !paint.hidden else { return }
            context.stroke(
                sweep(center, radius, to: share), with: .color(paint.tint),
                style: StrokeStyle(lineWidth: width, lineCap: .round))
            if share < 1 {
                head(at: point(center, radius, share), diameter: headSize, solid: true, paint: paint, in: &context)
            }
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
