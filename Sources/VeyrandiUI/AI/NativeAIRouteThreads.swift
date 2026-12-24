#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct NativeAIRouteLook: Sendable {
        static let height: CGFloat = 72
        static let weightLimit: CGFloat = 2.6
        static let threads: [CGFloat] = [-1, -0.5, 0, 0.5, 1]
        static let columns: CGFloat = 3
        private static let node = NativeChartStyle.markDiameter
        private static let step: CGFloat = 3

        let paint: LumenThreadPaint
        let ground: Color
        let width: CGFloat
        let leaving: CGFloat
        let gather: CGFloat
        let relay: CGFloat
        let gate: CGFloat
        let sends: Bool
        let run: Double

        private var middle: CGFloat { Self.height / 2 }
        private var edge: CGFloat { mix(width - paint.weight(), width / Self.columns) }
        private var end: CGFloat { mix(width - 16, width - Self.node / 2) }
        private var stop: CGFloat { width / 2 }
        private var inner: CGFloat { min(edge - 8 * gate, end) }
        private var outer: CGFloat { edge + 8 * gate }

        private func mix(_ inside: CGFloat, _ outside: CGFloat) -> CGFloat { inside + (outside - inside) * leaving }

        private func spread(at place: CGFloat) -> CGFloat {
            let funnel = 0.5 + 0.5 * cos(.pi * min(max(place / max(end, 1), 0), 1))
            let distance = (place - stop) / max(width * 0.08, 1)
            let knot = 1 - relay * exp(-distance * distance)
            return (middle - 12) * (0.5 + (funnel - 0.5) * gather) * knot
        }

        private func bundle(_ start: CGFloat, _ finish: CGFloat) -> Path {
            var path = Path()
            guard finish > start else { return path }
            let places = Array(stride(from: start, to: finish, by: Self.step)) + [finish]
            for thread in Self.threads {
                path.addLines(places.map { CGPoint(x: $0, y: middle + spread(at: $0) * thread) })
            }
            return path
        }

        func draw(in context: inout GraphicsContext) {
            guard width > 0 else { return }
            let inside = paint.dim + (paint.spent - paint.dim) * Double(gather)
            context.stroke(bundle(0, inner), with: .color(paint.ink.opacity(inside)), style: paint.style())
            border(in: &context)
            context.stroke(held, with: .color(paint.ink.opacity(paint.spent)), style: paint.style())
            sent(in: &context)
            light(in: &context)
            nodes(in: &context)
        }

        private var held: Path {
            guard gate > 0.05 else { return bundle(outer, end) }
            let dash = LumenThreadPaint.dash[0]
            var path = Path()
            for start in stride(from: outer, to: end, by: dash + (LumenThreadPaint.dash[1] + paint.weight()) * gate) {
                path.addPath(bundle(start, min(start + dash, end)))
            }
            return path
        }

        private var head: CGFloat { 1.25 * Motion.phase(run, in: 0.2...1) }

        private func sent(in context: inout GraphicsContext) {
            let front = run < 1 ? min(max(head * end, outer), end) : end
            let earlier = Double(1 - gate) * (1 - Motion.phase(run, in: 0...0.2))
            context.stroke(
                bundle(outer, front), with: .color(paint.tint.opacity(1 - gate)), style: paint.style(lit: true))
            context.stroke(
                bundle(front, end), with: .color(paint.tint.opacity(earlier)), style: paint.style(lit: true))
        }

        private func border(in context: inout GraphicsContext) {
            let opening = (spread(at: edge) + 4) * (1 - gate)
            var path = Path()
            path.move(to: CGPoint(x: edge, y: 2))
            path.addLine(to: CGPoint(x: edge, y: middle - opening))
            path.move(to: CGPoint(x: edge, y: middle + opening))
            path.addLine(to: CGPoint(x: edge, y: Self.height - 2))
            context.stroke(path, with: .color(paint.ink.opacity(paint.spent)), style: paint.style())
        }

        private func light(in context: inout GraphicsContext) {
            guard run < 1 else { return }
            let last = sends ? end : inner
            paint.run(
                LumenThreadRun(head: head, track: 0...max(last, 1), first: 0, last: last, fade: gather),
                color: paint.tint, in: &context, part: bundle)
        }

        private func nodes(in context: inout GraphicsContext) {
            if relay > 0 {
                let ring = disc(stop, Self.node * relay)
                context.fill(ring, with: .color(ground))
                context.stroke(
                    ring, with: .color(paint.ink.opacity(relay * gate * paint.spent)), style: paint.style(lit: true))
                context.stroke(
                    ring, with: .color(paint.tint.opacity(relay * (1 - gate))), style: paint.style(lit: true))
            }
            if gather > 0 { context.fill(disc(end, Self.node * gather), with: .color(paint.tint)) }
        }

        private func disc(_ place: CGFloat, _ side: CGFloat) -> Path {
            Path(ellipseIn: CGRect(x: place - side / 2, y: middle - side / 2, width: side, height: side))
        }
    }

    @Animatable
    struct NativeAIRouteThreads: View {
        @AnimatableIgnored let paint: LumenThreadPaint
        @AnimatableIgnored let turn: Double
        @AnimatableIgnored let sends: Bool
        var pass: Double
        var leaving: CGFloat
        var gather: CGFloat
        var relay: CGFloat
        var gate: CGFloat

        var body: some View {
            Canvas { context, size in
                NativeAIRouteLook(
                    paint: paint, ground: Lumen.card, width: size.width, leaving: leaving, gather: gather, relay: relay,
                    gate: gate, sends: sends, run: pass - turn + 1
                )
                .draw(in: &context)
            }
            .frame(height: NativeAIRouteLook.height)
        }
    }

    extension NativeAIRouteThreads {
        init(_ route: NativeAIDataRoute, paint: LumenThreadPaint, passes: Double) {
            self.init(
                paint: paint, turn: passes, sends: route.stop == .recipient, pass: passes,
                leaving: route.leaves ? 1 : 0, gather: route.answers ? 1 : 0, relay: route.relays ? 1 : 0,
                gate: route.stop == .recipient ? 0 : 1)
        }
    }
#endif
