#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativeAnswerLoop {
        private static let lean = 0.16

        let line: Path
        let eye: Path

        init(step: Double, width: Double, height: Double) {
            let half = width / 2
            let arm = [
                CGPoint(x: -step / 2, y: 0), CGPoint(x: -step / 8, y: 0), CGPoint(x: half, y: height * 0.24),
                CGPoint(x: half, y: height * 0.62),
            ]
            let knot = Self.tail(of: arm)
            line = Self.path(arm, half: half, height: height)
            eye = Self.path(knot, half: half, height: height)
        }

        static func place(center: Double, base: Double) -> CGAffineTransform {
            CGAffineTransform(a: 1, b: 0, c: lean, d: -1, tx: center, ty: base)
        }

        private static func path(_ arm: [CGPoint], half: Double, height: Double) -> Path {
            let back = arm.map { CGPoint(x: -$0.x, y: $0.y) }
            let top = CGPoint(x: 0, y: height)
            return Path { path in
                path.move(to: arm[0])
                path.addCurve(to: arm[3], control1: arm[1], control2: arm[2])
                path.addCurve(
                    to: top, control1: CGPoint(x: half, y: height * 0.86), control2: CGPoint(x: half * 0.62, y: height))
                path.addCurve(
                    to: back[3], control1: CGPoint(x: -half * 0.62, y: height),
                    control2: CGPoint(x: -half, y: height * 0.86))
                path.addCurve(to: back[0], control1: back[2], control2: back[1])
            }
        }

        private static func tail(of arm: [CGPoint]) -> [CGPoint] {
            var low = 0.0
            var high = 1.0
            for _ in 0..<16 {
                let middle = (low + high) / 2
                if tail(of: arm, from: middle)[0].x < 0 { low = middle } else { high = middle }
            }
            return tail(of: arm, from: high)
        }

        private static func tail(of arm: [CGPoint], from part: Double) -> [CGPoint] {
            var row = arm
            var tail = [arm[3]]
            while row.count > 1 {
                row = zip(row, row.dropFirst()).map { first, second in
                    CGPoint(x: first.x + (second.x - first.x) * part, y: first.y + (second.y - first.y) * part)
                }
                tail.insert(row[row.count - 1], at: 0)
            }
            return tail
        }
    }

    private struct NativeAnswerThreadDrawing: View, Animatable {
        var answered: Double
        var marked: Double
        let paint: LumenThreadPaint

        var animatableData: AnimatablePair<Double, Double> {
            get { AnimatablePair(answered, marked) }
            set {
                answered = newValue.first
                marked = newValue.second
            }
        }

        var body: some View {
            Canvas { [answered, marked, paint] context, size in
                let least = Double(NativePurchasePatterns.minimumAnswers)
                let whole = answered.rounded(.down)
                let places = max(least, whole + min((answered - whole) * 2, 1))
                let step = (size.width - 1 - size.height * 0.15) / places
                let loop = NativeAnswerLoop(
                    step: step, width: min(size.height * 0.6, step * 0.78), height: size.height - 6)
                var pen = paint.style()
                pen.lineWidth = min(pen.lineWidth, step * 0.22)
                var lit = paint.style(lit: true)
                lit.lineWidth = min(lit.lineWidth, step * 0.22)
                let spots = (0..<Int(places.rounded(.up))).map { index in
                    NativeAnswerLoop.place(center: 1 + (Double(index) + 0.5) * step, base: size.height - 3)
                }
                var open = Path()
                for (index, place) in spots.enumerated() where Double(index) < least && answered < Double(index + 1) {
                    open.addPath(loop.line, transform: place)
                }
                context.stroke(
                    open, with: .color(paint.ink.opacity(paint.dim)),
                    style: StrokeStyle(lineWidth: pen.lineWidth, lineCap: .round, dash: LumenThreadPaint.dash))
                for (index, place) in spots.enumerated() {
                    let wound = min(max(answered - Double(index), 0), 1)
                    let filled = min(max(marked - Double(index), 0), 1) * Motion.phase(wound, in: 0.6...1)
                    let line = loop.line.applying(place)
                    context.stroke(line.trimmedPath(from: 0, to: wound), with: .color(paint.ink), style: pen)
                    if filled > 0 {
                        let shade = GraphicsContext.Shading.color(paint.tint.opacity(filled))
                        context.fill(loop.eye.applying(place), with: shade)
                        context.stroke(line, with: shade, style: lit)
                    }
                }
            }
        }
    }

    struct NativeAnswerThread: View {
        let answered: Int
        let marked: Int
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @ScaledMetric(relativeTo: .body) private var height: CGFloat = 34
        @ScaledMetric(relativeTo: .body) private var line = LumenThreadPaint.line

        var body: some View {
            ZStack {
                NativeAnswerThreadDrawing(
                    answered: Double(answered), marked: Double(marked),
                    paint: LumenThreadPaint(
                        ink: OverviewColors(palette: palette).ink, tint: Lumen.tint(palette),
                        dark: colorScheme == .dark, plain: contrast == .increased,
                        line: min(line, LumenReserveLook.weightLimit))
                )
                .id(reduceMotion ? [answered, marked] : [])
                .transition(.opacity)
            }
            .frame(height: min(height, 60)).frame(maxWidth: 520)
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
            .animation(Motion.settle(reduceMotion ? Motion.reduced : Motion.long), value: [answered, marked])
            .accessibilityHidden(true)
        }
    }

    struct NativeAnswerLoopKey: View {
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @ScaledMetric(relativeTo: .footnote) private var side: CGFloat = 16
        @ScaledMetric(relativeTo: .footnote) private var line = LumenThreadPaint.line

        var body: some View {
            let paint = LumenThreadPaint(
                tint: Lumen.tint(palette), dark: colorScheme == .dark, plain: contrast == .increased, line: line)
            Canvas { [paint] context, size in
                let pen = paint.style(lit: true)
                let loop = NativeAnswerLoop(
                    step: size.width - pen.lineWidth, width: size.width * 0.6, height: size.height - pen.lineWidth)
                let place = NativeAnswerLoop.place(center: size.width / 2, base: size.height - pen.lineWidth / 2)
                context.fill(loop.eye.applying(place), with: .color(paint.tint))
                context.stroke(loop.line.applying(place), with: .color(paint.tint), style: pen)
            }
            .frame(width: side, height: side)
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
            .accessibilityHidden(true)
        }
    }
#endif
