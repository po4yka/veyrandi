#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct NativeFirstMarkMotion: ViewModifier {
        let line: LumenDayLine
        let hidden: Bool
        let landing: NativeFirstMark?
        let covered: Bool
        let landed: () -> Void
        @State private var release = 0.0
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        private struct Cue: Hashable {
            let slot: Int?
            let covered: Bool
        }

        private var slot: Int? {
            landing != nil && !reduceMotion && line.marked == 1 ? line.step(from: nil, forward: true) : nil
        }

        func body(content: Content) -> some View {
            let slot = slot
            content
                .mask {
                    NativeFirstMarkWindow(line: line, slot: slot, release: release)
                }
                .overlay(alignment: .top) {
                    if let slot {
                        NativeFirstMarkThreads(line: line, slot: slot, hidden: hidden, release: release)
                            .frame(height: NativeFirstMarkThreads.height)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
                .padding(.bottom, slot == nil ? 0 : NativeMonthThreads.pull * (1 - release))
                .task(id: Cue(slot: slot, covered: covered)) { await play(slot) }
        }

        private func play(_ slot: Int?) async {
            guard let landing, slot != nil, !covered else { return }
            do {
                try await Task.sleep(for: Motion.long)
            } catch { return }
            withAnimation(landing.ofBook ? Motion.lumen : Motion.settle()) {
                release = 1
            } completion: {
                landed()
                release = 0
            }
        }
    }

    private struct NativeFirstMarkWindow: Shape {
        static let strand: CGFloat = 10

        let line: LumenDayLine
        let slot: Int?
        var release: Double

        var animatableData: Double {
            get { release }
            set { release = newValue }
        }

        static func lit(_ release: Double) -> Double {
            Motion.phase(Motion.settleTime(reaching: release), in: 0.2...1)
        }

        func path(in rect: CGRect) -> Path {
            guard let slot else { return Path(rect) }
            let part = (Double(slot) + 0.5) / Double(max(line.slots.count, 1))
            let center = rect.minX + rect.width * CGFloat(part)
            let reach = max(center - rect.minX, rect.maxX - center) * CGFloat(Self.lit(release))
            let half = max(reach, Self.strand / 2)
            return Path(CGRect(x: center - half, y: rect.minY, width: 2 * half, height: rect.height))
        }
    }

    private struct NativeFirstMarkThreads: View, Animatable {
        static let height: CGFloat = 44 + NativeMonthThreads.pull

        let line: LumenDayLine
        let slot: Int
        let hidden: Bool
        var release: Double
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .body) private var stroke = LumenThreadPaint.line

        var animatableData: Double {
            get { release }
            set { release = newValue }
        }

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
                let delay = 0.5 * distance(day) / far
                let free = Motion.phase(time, in: delay...(delay + 0.5))
                guard free < 1 else { continue }
                context.stroke(
                    threads.thread(
                        from: CGPoint(x: threads.place(threads.middle(day)), y: level), to: knot, free: free),
                    with: threads.faint, style: threads.fine)
            }
            context.stroke(threads.line(start, knot), with: threads.lit, style: threads.paint.style())
            var bead = context
            bead.opacity = 1 - Motion.phase(time, in: 0.8...1)
            threads.paint.head(at: knot, color: threads.paint.tint, in: &bead)
        }

        private func distance(_ day: Int) -> Double { abs(Double(day - slot)) }

        private func waiting(in context: inout GraphicsContext) {
            let lit = NativeFirstMarkWindow.lit(release) * far
            let half = 0.5 / Double(max(line.slots.count, 1))
            for day in line.slots.indices where day != slot && distance(day) > lit {
                let middle = threads.middle(day)
                context.stroke(
                    threads.line(
                        CGPoint(x: threads.place(middle - half), y: level),
                        CGPoint(x: threads.place(middle + half), y: level)),
                    with: threads.faint, style: StrokeStyle(lineWidth: threads.paint.weight(), lineCap: .butt))
            }
        }
    }
#endif
