#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    enum NativePlanRoute: String, CaseIterable, Sendable {
        case purchase, expense, check, back

        var creates: Bool { self != .back }
    }

    struct NativePlanMark: Equatable, Sendable {
        let route: NativePlanRoute
        let lit: Double
        let filled: Bool
        let stencil: Bool

        init(_ plan: NativePlan, waiting: Bool) {
            route = waiting ? .check : NativePlanRoute(plan.kind)
            filled =
                switch (plan.status, plan.wishlist) {
                case (.completed, _), (.active, .bought), (.active, .boughtWithoutRecord): true
                default: false
                }
            stencil = plan.status == .draft
            lit = plan.status == .active || plan.status == .completed ? 1 : 0
        }
    }

    extension NativePlanRoute {
        init(_ kind: PlanKind) { self = kind == .purchase ? .purchase : .expense }
    }

    struct NativePlanThreadFigure: Equatable, Sendable {
        static let row: CGFloat = 36

        let route: NativePlanRoute
        let origin: CGFloat
        let end: CGFloat
        let width: CGFloat
        let scale: CGFloat

        var start: CGFloat { 5 * scale }
        var bead: CGFloat { 5 * scale }
        private var ring: CGFloat { 5.5 * scale }
        private var ringEdge: CGFloat { width - 2 * ring - scale }
        private var turn: CGFloat { along(0.35) }
        private var pause: CGFloat { along(0.5) }
        private var level: CGFloat { route == .back ? end - ring : end }

        var beads: [CGFloat] { route == .expense ? [along(0.4), along(0.75)] : [] }

        private func along(_ part: CGFloat) -> CGFloat { start + (ringEdge - start) * part }

        var line: Path {
            Path { path in
                let drop = level - origin
                path.move(to: CGPoint(x: start, y: origin))
                path.addCurve(
                    to: CGPoint(x: turn, y: level), control1: CGPoint(x: start, y: origin + drop * 0.8),
                    control2: CGPoint(x: start + (turn - start) * 0.2, y: level))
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
                    center: CGPoint(x: ringEdge + ring, y: level), radius: ring, startAngle: .degrees(180),
                    endAngle: .degrees(540), clockwise: false)
            }
        }

        private func addPause(to path: inout Path) {
            path.addLine(to: CGPoint(x: pause, y: level))
            path.addArc(
                center: CGPoint(x: pause, y: level - ring), radius: ring, startAngle: .degrees(90),
                endAngle: .degrees(-270), clockwise: true)
        }

        private func addReturn(to path: inout Path) {
            let edge = ringEdge + ring
            let wing = 4 * scale
            path.addLine(to: CGPoint(x: edge, y: level))
            path.addArc(
                center: CGPoint(x: edge, y: end), radius: ring, startAngle: .degrees(-90), endAngle: .degrees(90),
                clockwise: false)
            let tip = CGPoint(x: pause, y: end + ring)
            path.addLine(to: tip)
            path.addLine(to: CGPoint(x: tip.x + wing, y: tip.y - wing))
            path.move(to: tip)
            path.addLine(to: CGPoint(x: tip.x + wing, y: tip.y + wing))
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
        let filled: Bool
        let stencil: Bool

        func draw(_ figure: NativePlanThreadFigure, in context: inout GraphicsContext) {
            context.opacity = kit.dim + (1 - kit.dim) * lit
            context.drawLayer { layer in
                if reach > 0 { line(figure, travel: min(reach / Self.arrival, 1), in: &layer) }
                if reach > Self.arrival { arrive(figure, in: &layer) }
                guard !stencil else { return }
                let side = (Self.source.choice + (Self.source.row - Self.source.choice) * settled) * figure.scale
                layer.fill(circle(CGPoint(x: figure.start, y: figure.origin), side), with: .color(kit.ink))
            }
        }

        private func arrive(_ figure: NativePlanThreadFigure, in context: inout GraphicsContext) {
            guard let ring = figure.target else { return }
            let color = kit.tint.mix(with: kit.ink, by: settled)
            let shown = ring.trimmedPath(from: 0, to: (reach - Self.arrival) / (1 - Self.arrival))
            context.stroke(shown, with: .color(color), style: style(figure, dashed: false))
            if filled { context.fill(shown, with: .color(color)) }
        }

        private func line(_ figure: NativePlanThreadFigure, travel: Double, in context: inout GraphicsContext) {
            let split = figure.tail == nil ? 1 : Self.pause
            let line = figure.line.trimmedPath(from: 0, to: min(travel / split, 1))
            let dashed = stencil && figure.tail == nil
            context.stroke(line, with: .color(kit.ink), style: style(figure, dashed: dashed))
            let front = line.currentPoint ?? .zero
            for bead in figure.beads where travel >= 1 || front.x >= bead {
                context.fill(circle(CGPoint(x: bead, y: figure.end), figure.bead), with: .color(kit.ink))
            }
            if let tail = figure.tail, travel > split {
                let part = tail.trimmedPath(from: 0, to: (travel - split) / (1 - split))
                context.stroke(part, with: .color(kit.ink), style: style(figure, dashed: true))
            } else if travel < 1 {
                context.fill(circle(front, kit.headSide), with: .color(kit.ink))
            }
        }

        private func style(_ figure: NativePlanThreadFigure, dashed: Bool) -> StrokeStyle {
            var style = kit.style(lit: lit > 0.5)
            if dashed { style.dash = LumenThreadPaint.dash.map { $0 * figure.scale } }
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
        var lit = 1.0
        var filled = false
        var stencil = false
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @ScaledMetric(relativeTo: .body) private var line = LumenThreadPaint.line

        private var scale: CGFloat { min(line / LumenThreadPaint.line, 1.5) }

        var body: some View {
            NativePlanThreadCanvas(
                route: route, scale: scale,
                kit: LumenThreadPaint(
                    tint: Lumen.tint(palette), dark: colorScheme == .dark, plain: contrast == .increased,
                    line: LumenThreadPaint.line * scale),
                filled: filled, stencil: stencil, origin: origin, end: end, width: width, reach: reach,
                settled: settled, lit: lit
            )
            .flipsForRightToLeftLayoutDirection(true)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    private struct NativePlanThreadCanvas: View, Animatable {
        let route: NativePlanRoute
        let scale: CGFloat
        let kit: LumenThreadPaint
        let filled: Bool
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
            let figure = NativePlanThreadFigure(route: route, origin: origin, end: end, width: width, scale: scale)
            let paint = NativePlanThreadPaint(
                kit: kit, reach: reach, settled: settled, lit: lit, filled: filled, stencil: stencil)
            Canvas { context, _ in paint.draw(figure, in: &context) }
        }
    }
#endif
