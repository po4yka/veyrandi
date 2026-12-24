#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct WeaveValues: VectorArithmetic, Sendable {
        static let lines = 4
        static let extras = 9
        static let stride = Weave.samples * 2 + extras
        static let zero = WeaveValues(values: [])

        var values: [Float]

        init(values: [Float]) { self.values = values }

        init(_ weave: Weave, group: Int) {
            var values: [Float] = []
            values.reserveCapacity(Self.stride * Self.lines)
            for index in 0..<Self.lines {
                let thread = weave.thread(group * Self.lines + index)
                for point in thread.points { values.append(Float(point.x)); values.append(Float(point.y)) }
                values += [
                    thread.ink, thread.dye, thread.solid.lowerBound, thread.solid.upperBound, thread.lit.lowerBound,
                    thread.lit.upperBound, thread.glow, thread.dot, thread.dotted,
                ].map { Float($0) }
            }
            self.values = values
        }

        var magnitudeSquared: Double { values.reduce(0) { $0 + Double($1 * $1) } }

        mutating func scale(by rhs: Double) {
            let factor = Float(rhs)
            for index in values.indices { values[index] *= factor }
        }

        static func + (lhs: Self, rhs: Self) -> Self {
            if lhs.values.isEmpty { return rhs }
            if rhs.values.isEmpty { return lhs }
            return Self(values: zip(lhs.values, rhs.values).map { $0 + $1 })
        }

        static func - (lhs: Self, rhs: Self) -> Self {
            if rhs.values.isEmpty { return lhs }
            if lhs.values.isEmpty { return Self(values: rhs.values.map { -$0 }) }
            return Self(values: zip(lhs.values, rhs.values).map { $0 - $1 })
        }

        func points(_ line: Int) -> [CGPoint] {
            let start = line * Self.stride
            return (0..<Weave.samples).map {
                CGPoint(x: Double(values[start + $0 * 2]), y: Double(values[start + $0 * 2 + 1]))
            }
        }

        func extra(_ line: Int, _ index: Int) -> Double {
            Double(values[line * Self.stride + Weave.samples * 2 + index])
        }
    }

    private struct WeaveLayer: View, Animatable {
        var values: WeaveValues
        let group: Int
        let paint: LumenThreadPaint
        let dyes: [Color]

        var animatableData: WeaveValues {
            get { values }
            set { values = newValue }
        }

        var body: some View {
            Canvas { @Sendable [values, group, paint, dyes] context, _ in
                for line in 0..<WeaveValues.lines {
                    let points = values.points(line)
                    let path = Path(Weave.path(points))
                    let strength = paint.plain ? 1.6 : 1
                    func stroke(_ part: Path, _ color: Color, _ opacity: Double, lit: Bool = false) {
                        guard opacity > 0.01 else { return }
                        context.stroke(part, with: .color(color.opacity(min(opacity, 1))), style: paint.style(lit: lit))
                    }
                    func stroke(from first: Int, _ color: Color, _ opacity: Double) {
                        let (start, end) = (values.extra(line, first), values.extra(line, first + 1))
                        guard end - start > 0.002 else { return }
                        let whole = start < 0.001 && end > 0.999
                        stroke(whole ? path : path.trimmedPath(from: start, to: end), color, opacity, lit: true)
                    }
                    stroke(path, paint.ink, values.extra(line, 0) * strength)
                    stroke(path, dyes[(group * WeaveValues.lines + line) / 10], values.extra(line, 1))
                    stroke(from: 2, paint.ink, paint.spent)
                    stroke(from: 4, paint.tint, values.extra(line, 6))
                    let dotted = values.extra(line, 8)
                    if dotted > 0.01 {
                        paint.head(
                            at: Weave.point(points, at: values.extra(line, 7)), color: paint.tint.opacity(dotted),
                            in: &context)
                    }
                }
            }
        }
    }

    struct WeaveStage: View {
        private struct Key: Hashable {
            let pose: WeavePose
            let width: Double
            let height: Double
        }

        let pose: WeavePose
        var follows = false
        @State private var isOpen = false
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.colorScheme) private var scheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @Environment(\.nativePalette) private var palette

        private static let groups = Weave.threads / WeaveValues.lines

        var body: some View {
            GeometryReader { geometry in
                let weave = Weave(pose: pose, size: geometry.size)
                let key = Key(pose: pose, width: geometry.size.width, height: geometry.size.height)
                ZStack {
                    ForEach(0..<Self.groups, id: \.self) { group in
                        WeaveLayer(
                            values: WeaveValues(weave, group: group), group: group, paint: paint,
                            dyes: NativePalette.allCases.map { ShellTint.color(for: $0) }
                        )
                        .animation(motion(group), value: key)
                    }
                }
                .id(reduceMotion && !follows ? key : nil)
                .transition(.opacity)
                .animation(reduceMotion && isOpen ? Motion.settle(Motion.reduced) : nil, value: key)
            }
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
            .accessibilityHidden(true)
            .task {
                do { try await Task.sleep(for: Motion.medium) } catch { return }
                isOpen = true
            }
        }

        private var paint: LumenThreadPaint {
            .init(
                tint: ShellTint.color(for: palette), dark: scheme == .dark, plain: contrast == .increased,
                line: LumenThreadPaint.line)
        }

        private func motion(_ group: Int) -> Animation? {
            guard isOpen, !reduceMotion, !follows else { return nil }
            return Motion.settle(Motion.lumenDuration * 0.8)
                .delay(Motion.seconds(Motion.stagger) * Double(group))
        }
    }
#endif
