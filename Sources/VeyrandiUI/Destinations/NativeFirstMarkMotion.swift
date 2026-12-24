#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    private enum NativeFirstMarkBeat {
        static let near = 0.35

        static func lit(_ release: Double) -> Double {
            Motion.phase(Motion.settleTime(reaching: release), in: 0.15...0.7)
        }

        static func fold(_ release: Double) -> Double {
            Motion.phase(Motion.settleTime(reaching: release), in: 0.6...1)
        }

        static func span(of slot: Int, in slots: Int, width: CGFloat, lit: Double) -> ClosedRange<CGFloat> {
            let center = width * (CGFloat(slot) + 0.5) / CGFloat(max(slots, 1))
            let half = max(max(center, width - center) * CGFloat(lit), 9)
            return center - half...center + half
        }
    }

    struct NativeFirstMarkCaption: ViewModifier, Animatable {
        let width: CGFloat
        var release: Double

        var animatableData: Double {
            get { release }
            set { release = newValue }
        }

        func body(content: Content) -> some View {
            let fold = NativeFirstMarkBeat.fold(release)
            content
                .mask(alignment: .leading) {
                    Rectangle().frame(maxWidth: fold < 1 ? width * CGFloat(fold) : .infinity)
                }
                .opacity(fold)
        }
    }

    struct NativeFirstMarkStage: ViewModifier, Animatable {
        let line: LumenDayLine
        let slot: Int?
        let hidden: Bool
        let room: CGFloat
        var release: Double

        var animatableData: Double {
            get { release }
            set { release = newValue }
        }

        func body(content: Content) -> some View {
            content
                .mask { NativeFirstMarkWindow(line: line, slot: slot, lit: NativeFirstMarkBeat.lit(release)) }
                .overlay(alignment: .top) {
                    if let slot {
                        NativeFirstMarkThreads(line: line, slot: slot, hidden: hidden, release: release)
                            .frame(height: NativeFirstMarkThreads.height)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
                .padding(.leading, slot == nil ? 0 : -room * (1 - NativeFirstMarkBeat.fold(release)))
        }
    }

    private struct NativeFirstMarkWindow: Shape {
        let line: LumenDayLine
        let slot: Int?
        let lit: Double

        func path(in rect: CGRect) -> Path {
            guard let slot else { return Path(rect) }
            let span = NativeFirstMarkBeat.span(of: slot, in: line.slots.count, width: rect.width, lit: lit)
            return Path(
                CGRect(
                    x: rect.minX + span.lowerBound, y: rect.minY, width: span.upperBound - span.lowerBound,
                    height: rect.height))
        }
    }

    private struct NativeFirstMarkThreads: View {
        static let height: CGFloat = 44 + NativeMonthThreads.pull

        let line: LumenDayLine
        let slot: Int
        let hidden: Bool
        let release: Double
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .body) private var stroke = LumenThreadPaint.line

        var body: some View {
            let paint = LumenThreadPaint(
                tint: Lumen.tint(palette), dark: colorScheme == .dark, plain: contrast == .increased,
                line: stroke + LumenDayLinePaint.extra)
            Canvas { context, size in
                NativeFirstMarkPaint(
                    line: line, slot: slot, hidden: hidden, release: release,
                    threads: .init(
                        days: line.slots.count, paint: paint, width: size.width, flipped: direction == .rightToLeft)
                )
                .draw(in: &context)
            }
        }
    }

    private struct NativeFirstMarkPaint {
        let line: LumenDayLine
        let slot: Int
        let hidden: Bool
        let release: Double
        let threads: NativeMonthThreads

        private var level: CGFloat { LumenDayLinePaint.level }
        private var time: Double { Motion.settleTime(reaching: release) }
        private var far: Double { Double(max(slot, line.slots.count - 1 - slot, 1)) }
        private var foot: CGFloat {
            if hidden { return level + LumenDayLinePaint.stub }
            return level + (44 - level - 4) * CGFloat(line.hang(slot))
        }

        func draw(in context: inout GraphicsContext) {
            guard release < 1 else { return }
            let start = CGPoint(x: threads.place(threads.middle(slot)), y: foot)
            let knot = CGPoint(x: start.x, y: foot + NativeMonthThreads.pull * CGFloat(1 - release))
            waiting(in: &context)
            for day in 0..<line.reached where day != slot {
                let delay = NativeFirstMarkBeat.near * distance(day) / far
                let free = Motion.phase(time, in: delay...(delay + NativeFirstMarkBeat.near))
                guard free < 1 else { continue }
                context.stroke(
                    threads.thread(
                        from: CGPoint(x: threads.place(threads.middle(day)), y: level), to: knot, free: free),
                    with: threads.faint, style: threads.fine)
            }
            context.stroke(threads.line(start, knot), with: threads.lit, style: threads.paint.style())
            var bead = context
            bead.opacity = 1 - Motion.phase(time, in: 0.6...0.8)
            threads.paint.head(at: knot, color: threads.paint.tint, in: &bead)
        }

        private func distance(_ day: Int) -> Double { abs(Double(day - slot)) }

        private func waiting(in context: inout GraphicsContext) {
            let width = threads.width
            let span = NativeFirstMarkBeat.span(
                of: slot, in: line.slots.count, width: width, lit: NativeFirstMarkBeat.lit(release))
            let ends = [threads.place(0), threads.place(1)].sorted()
            let dark = threads.flipped ? width - span.upperBound...width - span.lowerBound : span
            for (start, end) in [(ends[0], dark.lowerBound), (dark.upperBound, ends[1])] where start < end {
                context.stroke(
                    threads.line(CGPoint(x: start, y: level), CGPoint(x: end, y: level)), with: threads.faint,
                    style: StrokeStyle(lineWidth: threads.paint.weight(), lineCap: .butt))
            }
        }
    }
#endif
