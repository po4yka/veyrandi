#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct NativeWaitThreadsMark: View {
        let threads: [NativeWaitThread]
        let still: Bool

        var body: some View {
            ZStack {
                NativeWaitInk { context, size, paint in
                    context.waitGate(at: NativeWaitCourse(lane: 0, width: size.width).gate, from: 14, to: 96, paint)
                }
                ForEach(threads) { thread in
                    NativeWaitThreadDrawing(
                        lane: Double(thread.lane), passed: thread.passed, way: Double(thread.way.rawValue)
                    )
                    .id(still ? AnyHashable(thread) : AnyHashable(thread.id))
                    .transition(still || thread.decided ? .opacity : .move(edge: .leading))
                }
            }
            .frame(height: 124)
            .clipped()
            .accessibilityHidden(true)
        }
    }

    struct NativeWaitThreadMark: View {
        let thread: NativeWaitThread
        @ScaledMetric(relativeTo: .body) private var side: CGFloat = 28

        var body: some View {
            NativeWaitInk { [thread] context, size, paint in
                let course = NativeWaitCourse(mark: size, inset: paint.headSide)
                context.waitGate(at: course.gate, from: size.height * 0.2, to: size.height * 0.6, paint)
                context.waitThread(course, passed: thread.passed, way: Double(thread.way.rawValue), paint)
            }
            .frame(width: side, height: side)
            .accessibilityHidden(true)
        }
    }

    private struct NativeWaitThreadDrawing: View, Animatable {
        var lane: Double
        var passed: Double
        var way: Double

        var animatableData: AnimatablePair<Double, AnimatablePair<Double, Double>> {
            get { .init(lane, .init(passed, way)) }
            set { (lane, passed, way) = (newValue.first, newValue.second.first, newValue.second.second) }
        }

        var body: some View {
            NativeWaitInk { [lane, passed, way] context, size, paint in
                context.waitThread(NativeWaitCourse(lane: lane, width: size.width), passed: passed, way: way, paint)
            }
        }
    }

    private struct NativeWaitInk: View {
        let draw: @Sendable (inout GraphicsContext, CGSize, LumenThreadPaint) -> Void
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @ScaledMetric(relativeTo: .body) private var line = LumenThreadPaint.line

        var body: some View {
            let paint = LumenThreadPaint(
                tint: Lumen.tint(palette), dark: colorScheme == .dark, plain: contrast == .increased, line: line)
            Canvas { [draw] context, size in draw(&context, size, paint) }
                .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
        }
    }

    private struct NativeWaitCourse {
        let start: CGFloat
        let gate: CGFloat
        let end: CGFloat
        let level: CGFloat
        let outLevel: CGFloat
        let turn: CGPoint
        let whole: Bool

        init(lane: Double, width: CGFloat) {
            start = 20
            gate = width * 0.76
            end = width - 20
            level = 22 + 11 * lane
            outLevel = 43 + 4 * lane
            turn = CGPoint(x: gate + 34 - 4 * lane, y: 122 - 3 * lane)
            whole = false
        }

        init(mark size: CGSize, inset: CGFloat) {
            start = inset
            gate = size.width * 0.72
            end = size.width - 1
            level = size.height * 0.4
            outLevel = level
            turn = CGPoint(x: end, y: size.height * 0.75)
            whole = true
        }

        private var bend: CGFloat { min(turn.x - gate, (turn.y - level) / 2) }

        func path(way: Double) -> (line: Path, gate: Double, rest: Double) {
            var line = Path()
            guard way < 0 else {
                line.move(to: CGPoint(x: start, y: level))
                let run: CGFloat = 24
                let shift = way > 0 ? outLevel - level : 0
                guard shift != 0 else {
                    line.addLine(to: CGPoint(x: end, y: level))
                    let length = end - start
                    return (line, (gate - start) / length, whole ? 0 : (gate + run - start) / length)
                }
                let angle = 2 * atan(abs(shift) / run)
                let radius = run / (2 * sin(angle))
                let reach = radius * tan(angle / 2)
                let entry = CGPoint(x: gate + reach, y: level)
                let exit = CGPoint(x: gate + run - reach, y: outLevel)
                let finish = CGPoint(x: end, y: outLevel)
                line.addArc(tangent1End: entry, tangent2End: exit, radius: radius)
                line.addArc(tangent1End: exit, tangent2End: finish, radius: radius)
                line.addLine(to: finish)
                let bent = gate - start + 2 * radius * angle
                let length = bent + end - gate - run
                return (line, (gate - start) / length, bent / length)
            }
            let corner = CGPoint(x: turn.x, y: level)
            let finish = CGPoint(x: start, y: turn.y)
            line.move(to: CGPoint(x: start, y: level))
            line.addArc(tangent1End: corner, tangent2End: turn, radius: bend)
            line.addArc(tangent1End: turn, tangent2End: finish, radius: bend)
            line.addLine(to: finish)
            let length = 2 * (turn.x - start) + turn.y - level - (4 - .pi) * bend
            return (line, (gate - start) / length, whole ? 0 : 0.5)
        }
    }

    extension GraphicsContext {
        fileprivate func waitGate(at place: CGFloat, from top: CGFloat, to foot: CGFloat, _ paint: LumenThreadPaint) {
            var line = Path()
            line.move(to: CGPoint(x: place, y: top))
            line.addLine(to: CGPoint(x: place, y: foot))
            stroke(line, with: .color(paint.ink.opacity(paint.dim)), style: paint.style())
        }

        fileprivate mutating func waitThread(
            _ course: NativeWaitCourse, passed: Double, way: Double, _ paint: LumenThreadPaint
        ) {
            let travel = abs(way)
            let path = course.path(way: way)
            let head = passed * path.gate + (1 - passed * path.gate) * travel
            let front = path.line.trimmedPath(from: 0, to: max(head, 0.001)).currentPoint ?? .zero
            if head < path.gate {
                var ahead = Path()
                ahead.move(to: CGPoint(x: course.gate, y: front.y))
                ahead.addLine(to: front)
                stroke(
                    ahead, with: .color(paint.ink.opacity(paint.dim)),
                    style: StrokeStyle(lineWidth: paint.weight(), dash: LumenThreadPaint.dash))
            }
            let color = paint.tint.mix(with: paint.ink, by: travel)
            stroke(
                path.line.trimmedPath(from: path.rest * travel, to: head),
                with: .color(color.opacity(1 + (paint.dim - 1) * travel)),
                style: paint.style(lit: passed >= 1 && travel == 0))
            if travel < 1 { paint.head(at: front, color: color.opacity(1 - travel), in: &self) }
        }
    }
#endif
