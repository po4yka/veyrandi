#if os(iOS)
    import SwiftUI

    enum NativeSheetKind: Hashable {
        case popover, form, largeForm

        var width: CGFloat {
            switch self {
            case .popover: 340
            case .form: 540
            case .largeForm: 720
            }
        }
    }

    extension View {
        func nativeLargeFormSheet() -> some View {
            presentationSizing(.page)
        }

        func nativePopoverSheet<Content: View>(
            isPresented: Binding<Bool>, @ViewBuilder content: @escaping () -> Content
        ) -> some View {
            popover(isPresented: isPresented) {
                content()
                    .frame(idealWidth: NativeSheetKind.popover.width, maxHeight: 420)
                    .presentationCompactAdaptation(.sheet)
            }
        }
    }
#endif
