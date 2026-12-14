#if DEBUG
    import SwiftUI

    struct BookWindowVariantInlineRow: View {
        @Binding var book: PrototypeBook

        var body: some View {
            Text(verbatim: "Variant InlineRow is not built.")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
#endif
