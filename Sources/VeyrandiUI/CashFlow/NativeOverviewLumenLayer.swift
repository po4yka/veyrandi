#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    struct NativeOverviewBlockSurface: ViewModifier {
        let kind: DashboardBlockKind
        let lead: Bool

        func body(content: Content) -> some View {
            if kind == .cashFlow {
                if lead { content } else { content.lumenEntrance() }
            } else if lead {
                content.lumenCard()
            } else {
                content.lumenCard().lumenEntrance()
            }
        }
    }
#endif
