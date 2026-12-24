#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativeCommitmentDelayPreview: View {
        let changed: Bool
        let pending: NativeCommitmentChange?
        let now: Date
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @PurchaseText private var text

        var body: some View {
            let front = pending == nil ? 0.0 : 1
            let elapsed = changed ? 0 : pending?.progress(at: now) ?? 0
            VStack(alignment: .leading, spacing: 8) {
                NativeCommitmentDelayRuler(front: front, elapsed: elapsed)
                    .animation(
                        reduceMotion ? Motion.settle(Motion.reduced) : Motion.lumen, value: [front, elapsed])
                if !changed {
                    Text.shell("A looser rule, a pause, or a delete applies after 48 hours.")
                } else if pending != nil {
                    Text.shell("This change is less strict, so it applies after 48 hours.")
                } else {
                    Text.shell("This change is stricter, so it applies at once.")
                }
                if let pending {
                    Text.shell("Change on \(text.instant(pending.effectiveAt))").foregroundStyle(Lumen.secondaryInk)
                }
            }
            .font(Font.allo(.footnote))
            .padding(.vertical, 4)
        }
    }

    struct NativeCommitmentDelayRuler: View {
        let front: Double
        var elapsed = 0.0
        @CommitmentThread private var paint

        var body: some View {
            NativeCommitmentDelayDrawing(front: front, elapsed: elapsed, paint: paint)
                .commitmentRedraw([front, elapsed])
                .accessibilityHidden(true)
        }
    }

    private struct NativeCommitmentDelayDrawing: View, Animatable {
        var front: Double
        var elapsed: Double
        let paint: LumenThreadPaint

        var animatableData: AnimatablePair<Double, Double> {
            get { .init(front, elapsed) }
            set { front = newValue.first; elapsed = newValue.second }
        }

        private static let hours = 48
        private static let growth = 4.0
        private static let rest = 0.25

        var body: some View {
            Canvas { [self] context, size in
                let strand = NativeCommitmentStrand(paint: paint, size: size, startRing: true, endRing: true)
                let reached = front * (Double(Self.hours) + Self.growth)
                let now = min(elapsed, front)
                var (behind, ahead) = (Path(), Path())
                for hour in 0..<Self.hours {
                    let share = Double(hour) / Double(Self.hours)
                    let grown = Motion.phase((reached - Double(hour)) / Self.growth)
                    guard abs(strand.place(front) - strand.place(share)) > strand.ring + paint.weight(),
                        abs(strand.place(now) - strand.place(share)) > paint.headSide
                    else { continue }
                    let lines = hour.isMultiple(of: 24) ? NativeCommitmentStrand.post : hour.isMultiple(of: 6) ? 7 : 4
                    let tick = strand.tick(share, lines: lines * (Self.rest + (1 - Self.rest) * grown))
                    if share < now { behind.addPath(tick) } else { ahead.addPath(tick) }
                }
                context.stroke(ahead, with: strand.ahead, style: paint.style())
                context.stroke(behind, with: .color(paint.tint), style: paint.style(lit: true))
                context.stroke(strand.circle(front), with: .color(paint.ink), style: paint.style(lit: true))
                paint.head(at: strand.point(now), color: paint.tint, in: &context)
            }
            .commitmentStrand(paint)
        }
    }
#endif
