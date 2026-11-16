#if os(iOS)
    import SwiftUI

    /// A part of the hero split bar.
    enum LumenHeroSide: Hashable, Sendable {
        case income
        case spending
    }

    /// The ink of the spending part, of its legend dot, and of the bar tracks. Increase Contrast makes them stronger.
    enum LumenHeroInk {
        static func spending(_ contrast: ColorSchemeContrast) -> Color {
            Color.primary.opacity(contrast == .increased ? 1 : 0.82)
        }

        static func track(_ contrast: ColorSchemeContrast) -> Color {
            Color.primary.opacity(contrast == .increased ? 0.16 : 0.08)
        }
    }

    /// The hero form of the split bar. Income grows from the leading end and spending from the trailing end; the two
    /// parts meet at the ratio. The bar fills when it first shows and
    /// fills again when `refill` changes (beat 3 of `LumenHeroMotion`). Reduce Motion shows the ratio at once.
    struct LumenHeroSplitBar<Refill: Equatable>: View {
        /// The income share from 0 to 1 of the sum of income and spending.
        let incomeShare: Double
        let refill: Refill
        @State private var shown = false
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            KeyframeAnimator(initialValue: 1.0, trigger: refill) { progress in
                LumenHeroSplitBarShape(
                    incomeShare: incomeShare, progress: reduceMotion ? 1 : (shown ? progress : 0))
            } keyframes: { _ in
                KeyframeTrack {
                    LinearKeyframe(0, duration: Motion.seconds(LumenHeroMotion.beat))
                    SpringKeyframe(
                        1, duration: Motion.seconds(LumenHeroMotion.fill),
                        spring: Motion.calmSpring(LumenHeroMotion.fill))
                }
            }
            .animation(reduceMotion ? nil : Motion.settle(), value: incomeShare)
            .onAppear {
                guard !shown else { return }
                if reduceMotion {
                    shown = true
                } else {
                    withAnimation(Motion.settle(LumenHeroMotion.fill).delay(Motion.seconds(LumenHeroMotion.beat))) {
                        shown = true
                    }
                }
            }
            .accessibilityHidden(true)
        }
    }

    private struct LumenHeroSplitBarShape: View {
        let incomeShare: Double
        let progress: Double
        @ScaledMetric(relativeTo: .body) private var height: CGFloat = 10
        @Environment(\.colorSchemeContrast) private var contrast

        var body: some View {
            GeometryReader { proxy in
                let share = max(0, min(1, incomeShare))
                let grown = max(0, min(1, progress))
                let gap: CGFloat = share == 0 || share == 1 ? 0 : 3
                let room = max(0, proxy.size.width - gap)
                ZStack {
                    Capsule().fill(LumenHeroInk.track(contrast))
                    if share > 0 {
                        part(.income, width: max(height, room * share * grown))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    if share < 1 {
                        part(.spending, width: max(height, room * (1 - share) * grown))
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }
            }
            .frame(height: height)
        }

        private func part(_ side: LumenHeroSide, width: CGFloat) -> some View {
            Capsule()
                .fill(side == .income ? Lumen.income : LumenHeroInk.spending(contrast))
                .frame(width: width)
        }
    }

    /// Today's place in the period: a thin rail, solid up to today, with a dot on today. It is a date fraction only.
    struct LumenHeroMonthRail: View {
        /// The part of the period up to the end of today, from 0 to 1.
        let fraction: Double
        @ScaledMetric(relativeTo: .caption) private var dot: CGFloat = 7
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.colorSchemeContrast) private var contrast

        var body: some View {
            GeometryReader { proxy in
                let today = proxy.size.width * max(0, min(1, fraction))
                ZStack(alignment: .leading) {
                    Capsule().fill(LumenHeroInk.track(contrast)).frame(height: 2)
                    Capsule().fill(Lumen.secondaryInk).frame(width: today, height: 2)
                    Circle()
                        .fill(Color.primary)
                        .frame(width: dot, height: dot)
                        .offset(x: max(0, min(proxy.size.width - dot, today - dot / 2)))
                }
                .frame(maxHeight: .infinity)
            }
            .frame(height: dot)
            .animation(reduceMotion ? nil : Motion.settle(), value: fraction)
            .accessibilityHidden(true)
        }
    }
#endif
