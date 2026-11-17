#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    /// The Lumen surface of a block. The Cash flow block draws its own open hero and card; a section block sits on one
    /// card and enters with the scroll. The lead block is on screen at launch, so it does not enter.
    struct NativeOverviewBlockSurface: ViewModifier {
        let kind: DashboardBlockKind
        let lead: Bool

        func body(content: Content) -> some View {
            if kind == .cashFlow {
                // The hero figure does not enter with the scroll; the Cash flow block draws its own hero and card.
                if lead { content } else { content.lumenEntrance() }
            } else if lead {
                content.lumenCard()
            } else {
                content.lumenCard().lumenEntrance()
            }
        }
    }

    /// Reads the tilt in its own view, so a tilt redraws only the aurora.
    struct NativeOverviewLumen: View {
        let mood: LumenMood
        /// The aurora drifts only while the hero is on screen in an active scene.
        let animated: Bool
        @Environment(LumenTilt.self) private var tilt: LumenTilt?

        var body: some View {
            LumenBackdrop(mood: mood, tilt: tilt?.value ?? .zero, animated: animated)
        }
    }
#endif
