#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    enum NativePlanRoute: String, CaseIterable, Sendable {
        case purchase, expense, check, back

        var creates: Bool { self == .purchase || self == .expense }
    }

    struct NativePlanMark: Equatable, Sendable {
        let route: NativePlanRoute
        let lit: Double

        init(_ plan: NativePlan, waiting: Bool) {
            route = waiting ? .check : NativePlanRoute(plan.kind)
            lit =
                switch (plan.status, plan.wishlist) {
                case (.completed, _), (_, .bought), (_, .boughtWithoutRecord): 1
                case (.active, _), (.onHold, _): 0.5
                case (.draft, _), (.cancelled, _): 0
                }
        }
    }

    extension NativePlanRoute {
        init(_ kind: PlanKind) { self = kind == .purchase ? .purchase : .expense }
    }

    struct NativePlanThreadFigure: Equatable, Sendable {
        static let start: CGFloat = 5
        static let ring: CGFloat = 5.5
        static let bead: CGFloat = 6
        static let loop: CGFloat = 6.5

        let route: NativePlanRoute
        let origin: CGFloat
        let end: CGFloat
        let width: CGFloat

        private var turn: CGFloat { width * 0.36 }
        private var pause: CGFloat { width * 0.56 }
        private var ringEdge: CGFloat { width - 2 * Self.ring - 1 }
        private var level: CGFloat { route == .back ? end - Self.ring : end }

        var beads: [CGFloat] { route == .expense ? [width * 0.5, width * 0.68] : [] }

        var line: Path {
            Path { path in
                let drop = level - origin
                path.move(to: CGPoint(x: Self.start, y: origin))
                path.addCurve(
                    to: CGPoint(x: turn, y: level), control1: CGPoint(x: Self.start, y: origin + drop * 0.8),
                    control2: CGPoint(x: Self.start + (turn - Self.start) * 0.2, y: level))
                switch route {
                case .purchase, .expense: path.addLine(to: CGPoint(x: ringEdge, y: level))
                case .check: addPause(to: &path)
                case .back: addReturn(to: &path)
                }
            }
        }

        var tail: Path? {
            guard route == .check else { return nil }
            return Path { path in
                path.move(to: CGPoint(x: pause, y: level))
                path.addLine(to: CGPoint(x: ringEdge, y: level))
            }
        }

        var target: Path? {
            guard route != .back else { return nil }
            return Path { path in
                path.addArc(
                    center: CGPoint(x: ringEdge + Self.ring, y: level), radius: Self.ring, startAngle: .degrees(180),
                    endAngle: .degrees(540), clockwise: false)
            }
        }

        private func addPause(to path: inout Path) {
            path.addLine(to: CGPoint(x: pause, y: level))
            path.addArc(
                center: CGPoint(x: pause, y: level - Self.loop), radius: Self.loop, startAngle: .degrees(90),
                endAngle: .degrees(-270), clockwise: true)
        }

        private func addReturn(to path: inout Path) {
            let edge = width - Self.ring - 1
            path.addLine(to: CGPoint(x: edge, y: level))
            path.addArc(
                center: CGPoint(x: edge, y: end), radius: Self.ring, startAngle: .degrees(-90), endAngle: .degrees(90),
                clockwise: false)
            let tip = CGPoint(x: pause, y: end + Self.ring)
            path.addLine(to: tip)
            path.addLine(to: CGPoint(x: tip.x + 4, y: tip.y - 4))
            path.move(to: tip)
            path.addLine(to: CGPoint(x: tip.x + 4, y: tip.y + 4))
        }
    }

    struct NativePlanThreadPaint: Equatable, Sendable {
        static let arrival = 0.85
        static let pause = 0.8
        static let source: (choice: CGFloat, row: CGFloat) = (8, 5)

        let kit: LumenThreadPaint
        let reach: Double
        let settled: Double
        let lit: Double
        let stencil: Bool

        func draw(_ figure: NativePlanThreadFigure, in context: inout GraphicsContext) {
            pass(figure, (kit.tint, 1 - settled), reach: reach, in: context)
            pass(figure, (kit.ink, settled * kit.dim), reach: reach, in: context)
            pass(figure, (kit.ink, settled), reach: lit * reach, filled: lit >= 1, in: context)
            guard !stencil else { return }
            let side = Self.source.choice + (Self.source.row - Self.source.choice) * settled
            let dot = circle(CGPoint(x: NativePlanThreadFigure.start, y: figure.origin), side)
            context.fill(dot, with: .color(kit.tint.mix(with: kit.ink, by: settled)))
        }

        private func pass(
            _ figure: NativePlanThreadFigure, _ ink: (color: Color, opacity: Double), reach: Double,
            filled: Bool = false, in context: GraphicsContext
        ) {
            guard ink.opacity > 0, reach > 0 else { return }
            var context = context
            context.opacity = ink.opacity
            context.drawLayer { layer in
                let travel = min(reach / Self.arrival, 1)
                line(figure, ink.color, travel: travel, in: &layer)
                guard reach > Self.arrival, let ring = figure.target else { return }
                let shown = ring.trimmedPath(from: 0, to: (reach - Self.arrival) / (1 - Self.arrival))
                layer.stroke(shown, with: .color(ink.color), style: style)
                if filled { layer.fill(shown, with: .color(ink.color)) }
            }
        }

        private func line(
            _ figure: NativePlanThreadFigure, _ color: Color, travel: Double, in context: inout GraphicsContext
        ) {
            let split = figure.tail == nil ? 1 : Self.pause
            let line = figure.line.trimmedPath(from: 0, to: min(travel / split, 1))
            context.stroke(line, with: .color(color), style: style)
            let front = line.currentPoint ?? .zero
            for bead in figure.beads where travel >= 1 || front.x + NativePlanThreadFigure.bead / 2 >= bead {
                let dot = circle(CGPoint(x: bead, y: figure.end), NativePlanThreadFigure.bead)
                context.fill(dot, with: .color(color))
            }
            if let tail = figure.tail, travel > split {
                var dashed = style
                dashed.dash = LumenThreadPaint.dash
                let part = tail.trimmedPath(from: 0, to: (travel - split) / (1 - split))
                context.stroke(part, with: .color(color), style: dashed)
            } else if travel < 1 {
                context.fill(circle(front, kit.headSide), with: .color(color))
            }
        }

        private var style: StrokeStyle {
            var style = kit.style(lit: true)
            if stencil { style.dash = LumenThreadPaint.dash }
            return style
        }

        private func circle(_ center: CGPoint, _ side: CGFloat) -> Path {
            Path(ellipseIn: CGRect(x: center.x - side / 2, y: center.y - side / 2, width: side, height: side))
        }
    }

    struct NativePlanThread: View {
        let route: NativePlanRoute
        let origin: CGFloat
        let end: CGFloat
        let width: CGFloat
        var reach = 1.0
        var settled = 1.0
        var lit = 0.0
        var stencil = false
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast

        var body: some View {
            NativePlanThreadCanvas(
                route: route,
                kit: LumenThreadPaint(
                    tint: Lumen.tint(palette), dark: colorScheme == .dark, plain: contrast == .increased,
                    line: LumenThreadPaint.line),
                stencil: stencil, origin: origin, end: end, width: width, reach: reach, settled: settled, lit: lit
            )
            .flipsForRightToLeftLayoutDirection(true)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    private struct NativePlanThreadCanvas: View, Animatable {
        let route: NativePlanRoute
        let kit: LumenThreadPaint
        let stencil: Bool
        var origin: CGFloat
        var end: CGFloat
        var width: CGFloat
        var reach: Double
        var settled: Double
        var lit: Double

        var animatableData: AnimatableValues<CGFloat, CGFloat, CGFloat, Double, Double, Double> {
            get { AnimatableValues(origin, end, width, reach, settled, lit) }
            set { (origin, end, width, reach, settled, lit) = newValue.value }
        }

        var body: some View {
            let figure = NativePlanThreadFigure(route: route, origin: origin, end: end, width: width)
            let paint = NativePlanThreadPaint(kit: kit, reach: reach, settled: settled, lit: lit, stencil: stencil)
            Canvas { context, _ in paint.draw(figure, in: &context) }
        }
    }
#endif
