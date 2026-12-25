#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    private struct LumenSheetGround: ViewModifier {
        static let darkOpacity = 0.7
        @Environment(\.colorScheme) private var scheme

        func body(content: Content) -> some View {
            content.background { Lumen.page.opacity(scheme == .dark ? Self.darkOpacity : 0).ignoresSafeArea() }
        }
    }

    extension View {
        func lumenSheetGround() -> some View { modifier(LumenSheetGround()) }
    }
#endif
