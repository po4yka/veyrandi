#if os(iOS)
    import SwiftUI

    private struct NativeWindowWidthKey: EnvironmentKey {
        static let defaultValue: CGFloat = 0
    }

    extension EnvironmentValues {
        /// The width of the window that hosts the shell, in points, for the layouts that DESIGN.md gates on the
        /// window and not on the page (section 11: the account balance history in a window about 1100 pt wide or
        /// wider). A visible sidebar makes a page narrower than its window, so a page cannot measure itself. Zero
        /// before the first layout.
        var nativeWindowWidth: CGFloat {
            get { self[NativeWindowWidthKey.self] }
            set { self[NativeWindowWidthKey.self] = newValue }
        }
    }

    /// Reads the width of the shell root into `nativeWindowWidth` for its content.
    struct NativeWindowWidthReader: ViewModifier {
        @State private var width: CGFloat = 0

        func body(content: Content) -> some View {
            content
                .onGeometryChange(for: CGFloat.self) {
                    $0.size.width
                } action: {
                    width = $0
                }
                .environment(\.nativeWindowWidth, width)
        }
    }
#endif
