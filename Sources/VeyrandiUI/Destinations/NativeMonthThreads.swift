#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct NativeMonthThreads {
        static let drop: CGFloat = 72
        static let pull: CGFloat = 20
        static let ring: CGFloat = 5

        let days: Int
        let paint: LumenThreadPaint
        let width: CGFloat
        let flipped: Bool

        private var inset: CGFloat { paint.headSide / 2 }

        var faint: GraphicsContext.Shading {
            .color(paint.ink.opacity(paint.plain ? LumenDayLinePaint.held : LumenDayLinePaint.out))
        }
        private var base: LumenThreadPaint {
            LumenThreadPaint(
                tint: paint.tint, dark: paint.dark, plain: paint.plain, line: paint.line - LumenDayLinePaint.extra)
        }
        var fine: StrokeStyle { base.style() }
        var strong: StrokeStyle { base.style(lit: true) }
        var lit: GraphicsContext.Shading { .color(paint.ink.opacity(LumenDayLinePaint.lit)) }

        func place(_ part: Double) -> CGFloat {
            let distance = inset + CGFloat(part) * max(width - 2 * inset, 1)
            return flipped ? width - distance : distance
        }

        func middle(_ day: Int) -> Double { (Double(day) + 0.5) / Double(max(days, 1)) }

        func thread(from start: CGPoint, to knot: CGPoint, free: Double = 0) -> Path {
            let end = CGPoint(
                x: knot.x + (start.x - knot.x) * free, y: knot.y + (start.y - knot.y) * free)
            let fall = end.y - start.y
            return Path {
                $0.move(to: start)
                $0.addCurve(
                    to: end, control1: CGPoint(x: start.x, y: start.y + fall * 0.6),
                    control2: CGPoint(x: end.x, y: start.y + fall * 0.35))
            }
        }

        func line(_ start: CGPoint, _ end: CGPoint) -> Path {
            Path {
                $0.move(to: start)
                $0.addLine(to: end)
            }
        }
    }

    struct NativeMonthThreadsMark: View, Animatable {
        let days: Int
        var reach: Double
        var entry: Double
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .body) private var stroke = LumenThreadPaint.line

        var animatableData: AnimatablePair<Double, Double> {
            get { .init(reach, entry) }
            set { (reach, entry) = (newValue.first, newValue.second) }
        }

        var body: some View {
            let paint = LumenThreadPaint(
                tint: Lumen.tint(palette), dark: colorScheme == .dark, plain: contrast == .increased,
                line: stroke + LumenDayLinePaint.extra)
            Canvas { [days, reach, entry, direction] context, size in
                let threads = NativeMonthThreads(
                    days: days, paint: paint, width: size.width, flipped: direction == .rightToLeft)
                let level = LumenDayLinePaint.bare / 2
                let ring = CGPoint(x: size.width / 2, y: size.height - NativeMonthThreads.ring - paint.weight())
                let knot = CGPoint(x: ring.x, y: ring.y - NativeMonthThreads.ring)
                for day in 0..<days where Double(day) < reach {
                    var thread = context
                    thread.opacity = min(reach - Double(day), 1)
                    thread.stroke(
                        threads.thread(from: CGPoint(x: threads.place(threads.middle(day)), y: level), to: knot),
                        with: threads.faint, style: threads.fine)
                }
                context.stroke(
                    threads.thread(from: CGPoint(x: threads.place(entry), y: level), to: knot), with: threads.lit,
                    style: threads.strong)
                let side = NativeMonthThreads.ring * 2
                context.stroke(
                    Path(ellipseIn: CGRect(x: ring.x - side / 2, y: ring.y - side / 2, width: side, height: side)),
                    with: threads.lit, style: threads.strong)
            }
            .accessibilityHidden(true)
        }
    }
#endif
