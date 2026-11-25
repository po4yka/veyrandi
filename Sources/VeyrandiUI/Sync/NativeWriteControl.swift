import SwiftUI

extension EnvironmentValues {
    @Entry var nativeBookWritable = true
}

#if os(iOS)
    extension View {
        func nativeWriteControl() -> some View { modifier(NativeWriteControl()) }
    }

    private struct NativeWriteControl: ViewModifier {
        @Environment(\.nativeBookWritable) private var writable

        func body(content: Content) -> some View {
            if writable { content }
        }
    }
#endif
