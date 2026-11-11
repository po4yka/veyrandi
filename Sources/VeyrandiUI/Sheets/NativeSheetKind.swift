#if os(iOS)
    import SwiftUI

    /// The iPad size of a sheet (DESIGN.md section 11, Sheets). A small sheet is a popover under its control; a sheet
    /// with a grid, a list of files, or many figures is a large form sheet; every other sheet keeps the form sheet.
    /// iPhone presents each kind as a sheet.
    enum NativeSheetKind: Hashable {
        case popover, form, largeForm

        /// The width of the presentation on iPad in points.
        var width: CGFloat {
            switch self {
            case .popover: 340
            case .form: 540
            case .largeForm: 720
            }
        }
    }

    extension View {
        /// A large form sheet on iPad: the system page size, wider than the form sheet.
        func nativeLargeFormSheet() -> some View {
            presentationSizing(.page)
        }

        /// A small sheet that opens as a popover under this control on iPad and as a sheet on iPhone.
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
