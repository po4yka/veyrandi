#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    extension EnvironmentValues {
        @Entry fileprivate var lumenSheetIsToned = false
    }

    private struct LumenSheetTone: View {
        static let darkOpacity = 0.7
        @Environment(\.colorScheme) private var scheme

        var body: some View { Lumen.page.opacity(scheme == .dark ? Self.darkOpacity : 0) }
    }

    private struct LumenInputDockGround: View {
        @Environment(\.lumenSheetIsToned) private var toned

        var body: some View {
            VStack(spacing: 0) {
                Divider()
                Color(uiColor: .systemBackground).overlay { if toned { LumenSheetTone() } }
            }
            .ignoresSafeArea(edges: [.horizontal, .bottom])
        }
    }

    extension View {
        func lumenSheetGround() -> some View {
            background { LumenSheetTone().ignoresSafeArea() }.environment(\.lumenSheetIsToned, true)
        }

        func lumenInputDock(_ active: Bool = true) -> some View {
            frame(maxWidth: .infinity).background { if active { LumenInputDockGround() } }
        }
    }
#endif
