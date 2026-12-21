#if os(iOS)
    import SwiftUI

    enum NativeEntryPage: Hashable { case payee, category, currency, rate }

    struct NativeEntryPageRow<Label: View>: View {
        let open: () -> Void
        @ViewBuilder let label: Label

        var body: some View {
            Button(action: open) {
                HStack(spacing: 8) {
                    label.foregroundStyle(Color.primary)
                    Image(systemName: "chevron.forward").font(Font.allo(.subheadline, weight: .medium))
                        .foregroundStyle(Color.primary).accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
        }
    }
#endif
