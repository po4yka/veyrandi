#if os(iOS)
    import SwiftUI

    private struct NativeWindowWidthKey: EnvironmentKey {
        static let defaultValue: CGFloat = 0
    }

    extension EnvironmentValues {
        var nativeWindowWidth: CGFloat {
            get { self[NativeWindowWidthKey.self] }
            set { self[NativeWindowWidthKey.self] = newValue }
        }
    }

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
