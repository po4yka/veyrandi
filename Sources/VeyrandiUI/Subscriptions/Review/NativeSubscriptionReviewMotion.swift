#if os(iOS)
    import SwiftUI

    extension AnyTransition {
        static func reviewStep(_ entry: AnyTransition = .opacity, reduceMotion: Bool) -> AnyTransition {
            let arrival = Motion.settle().delay(Motion.seconds(Motion.fast))
            return reduceMotion
                ? .asymmetric(insertion: .opacity.animation(Motion.fade), removal: .identity)
                : .asymmetric(
                    insertion: entry.animation(arrival), removal: .opacity.animation(Motion.settle(Motion.fast)))
        }
    }

    extension View {
        func pinnedToRowTop() -> some View {
            fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: 0, maxHeight: .infinity, alignment: .top)
        }
    }
#endif
