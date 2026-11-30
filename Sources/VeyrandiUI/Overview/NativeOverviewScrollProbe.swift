#if DEBUG && os(iOS)
    import SwiftUI

    struct NativeOverviewScrollProbe: ViewModifier {
        @State private var position = ScrollPosition()
        private static let travel = LumenLaunchArgument.double("overview-probe-travel")
        private static let period = LumenLaunchArgument.double("overview-probe-period") ?? 24
        private static let offset = LumenLaunchArgument.double("overview-probe-offset")

        func body(content: Content) -> some View {
            if let travel = Self.travel {
                content.scrollPosition($position).background {
                    TimelineView(.animation) { context in
                        let turn = context.date.timeIntervalSince1970 / Self.period
                        let part = abs(2 * (turn - turn.rounded(.down)) - 1)
                        Color.clear.onChange(of: context.date) { position.scrollTo(y: travel * (1 - part)) }
                    }
                }
            } else if let offset = Self.offset {
                content.scrollPosition($position).task {
                    try? await Task.sleep(for: .seconds(3))
                    position.scrollTo(y: offset)
                }
            } else {
                content
            }
        }
    }
#endif
