#if DEBUG
    import SwiftUI

    struct BookWindowVariantInspector: View {
        @Binding var book: PrototypeBook

        var body: some View {
            Text(verbatim: "Variant Inspector is not built.")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
#endif
