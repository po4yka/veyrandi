#if DEBUG
    import SwiftUI

    struct BookWindowVariantSheet: View {
        @Binding var book: PrototypeBook

        var body: some View {
            Text(verbatim: "Variant Sheet is not built.")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
#endif
