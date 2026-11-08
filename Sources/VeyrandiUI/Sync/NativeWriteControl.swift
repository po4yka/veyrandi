#if os(iOS)
    import SwiftUI

    extension EnvironmentValues {
        /// False when this person cannot change the open book: a Viewer, or a person whose access ended. The write
        /// boundary refuses the change in all cases; this value only removes the controls that would start one.
        @Entry var nativeBookWritable = true
    }

    extension View {
        /// Removes a control that starts a change to the book while this person cannot change it.
        func nativeWriteControl() -> some View { modifier(NativeWriteControl()) }
    }

    private struct NativeWriteControl: ViewModifier {
        @Environment(\.nativeBookWritable) private var writable

        func body(content: Content) -> some View {
            if writable { content }
        }
    }
#endif
