#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct NativeCommitmentWaitTrack: View {
        let days: Int
        var next: Int?
        var waiting: [Double] = []
        @CommitmentThread private var paint
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        static func ticks(_ days: Int) -> Int {
            let step = days <= 31 ? 1 : days <= 217 ? 7 : 30
            return (days + step - 1) / step + 1
        }

        var body: some View {
            let rule = [days, next ?? days]
            NativeCommitmentWaitDrawing(
                ticks: Double(Self.ticks(days)), next: next.map { Double($0) / Double(max(days, 1)) } ?? 1,
                waiting: waiting, paint: paint
            )
            .commitmentRedraw(rule)
            .animation(Motion.settle(reduceMotion ? Motion.reduced : Motion.medium), value: rule)
            .accessibilityHidden(true)
        }
    }

    struct NativeCommitmentWaitDrawing: View, Animatable {
        var ticks: Double
        var next = 1.0
        let waiting: [Double]
        let paint: LumenThreadPaint

        var animatableData: AnimatablePair<Double, Double> {
            get { .init(ticks, next) }
            set { ticks = newValue.first; next = newValue.second }
        }

        private static let day: CGFloat = 4

        var body: some View {
            Canvas { [self] context, size in
                let strand = NativeCommitmentStrand(paint: paint, size: size, endRing: true)
                let passed = waiting.max() ?? 0
                var behind = strand.thread(0, passed, gap: passed < 1 ? 0 : strand.ring)
                var ahead = strand.thread(passed, 1, gap: strand.ring)
                for index in 0..<Int(ticks.rounded(.up)) {
                    let share = Double(index) / max(ticks - 1, 1)
                    guard strand.place(1) - strand.place(share) > strand.ring + paint.headSide else { continue }
                    let tick = strand.tick(share, lines: Self.day)
                    if share < passed { behind.addPath(tick) } else { ahead.addPath(tick) }
                }
                context.stroke(ahead, with: strand.ahead, style: paint.style())
                context.stroke(behind, with: .color(paint.tint), style: paint.style(lit: true))
                if next < 0.999 {
                    context.blendMode = .destinationOut
                    context.fill(strand.circle(next), with: .color(.black))
                    context.blendMode = .normal
                    context.stroke(strand.circle(next), with: strand.ahead, style: strand.dashed)
                }
                context.stroke(strand.circle(1), with: .color(paint.ink), style: paint.style(lit: true))
                for share in waiting { paint.head(at: strand.point(share), color: paint.tint, in: &context) }
            }
            .frame(height: NativeCommitmentStrand.height(paint))
        }
    }
#endif
