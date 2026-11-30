#if os(iOS)
    import SwiftUI

    struct LumenTileGoal: View {
        let fraction: Double?
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.lumenTileGrowth) private var growth

        var body: some View {
            LumenGoalMark(shape: .tile, share: fraction ?? 0, growth: growth, hidden: fraction == nil)
                .frame(height: LumenGoalShape.tile.tall)
                .frame(maxWidth: .infinity)
                .animation(reduceMotion ? nil : Motion.settle(Motion.lumenDuration), value: growth)
                .animation(reduceMotion ? nil : Motion.settle(), value: fraction)
        }
    }
#endif
