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
        let ink: Color
        let guide: Color

        var animatableData: AnimatablePair<Double, Double> {
            get { AnimatablePair(answered, marked) }
            set {
                answered = newValue.first
                marked = newValue.second
            }
        }

        var body: some View {
            Canvas { [answered, marked, ink, guide] context, size in
                let least = Double(NativePurchasePatterns.minimumAnswers)
                let places = max(least, answered)
                let step = (size.width - 6) / places
                let loop = NativeAnswerLoop(step: step, width: min(20, step * 0.78), height: size.height - 6)
                let pen = StrokeStyle(lineWidth: min(1.6, step * 0.22), lineCap: .round, lineJoin: .round)
                let dots = StrokeStyle(lineWidth: 1.4, lineCap: .round, dash: [0.1, 3.6])
                for index in 0..<Int(places.rounded(.up)) {
                    let wound = min(max(answered - Double(index), 0), 1)
                    let filled = min(max(marked - Double(index), 0), 1) * Motion.phase(wound, in: 0.6...1)
                    let place = NativeAnswerLoop.place(
                        center: 1 + (Double(index) + 0.5) * step, base: size.height - 3)
                    let line = loop.line.applying(place)
                    if wound < 1, Double(index) < least { context.stroke(line, with: .color(guide), style: dots) }
                    context.fill(loop.eye.applying(place), with: .color(ink.opacity(filled)))
                    context.stroke(line.trimmedPath(from: 0, to: wound), with: .color(ink), style: pen)
                }
            }
        }
    }

    struct NativeAnswerThread: View {
        let answered: Int
        let marked: Int
        @Environment(\.nativePalette) private var palette
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @ScaledMetric(relativeTo: .body) private var height: CGFloat = 34

        var body: some View {
            NativeAnswerThreadDrawing(
                answered: Double(answered), marked: Double(marked), ink: OverviewColors(palette: palette).ink,
                guide: Lumen.secondaryInk
            )
            .frame(height: height).frame(maxWidth: 520)
            .animation(reduceMotion ? nil : Motion.settle(Motion.long), value: [answered, marked])
            .accessibilityHidden(true)
        }
    }

    struct NativeAnswerLoopKey: View {
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .footnote) private var side: CGFloat = 16

        var body: some View {
            Canvas { [ink = OverviewColors(palette: palette).ink] context, size in
                let loop = NativeAnswerLoop(step: size.width - 2, width: size.width * 0.6, height: size.height - 2)
                let place = NativeAnswerLoop.place(center: size.width / 2, base: size.height - 1)
                context.fill(loop.eye.applying(place), with: .color(ink))
                context.stroke(loop.line.applying(place), with: .color(ink), lineWidth: 1.2)
            }
            .frame(width: side, height: side)
            .accessibilityHidden(true)
        }
    }
#endif
