#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct NativeEntryTransferThread: View {
        let from: String
        let destination: String

        init(from: String, to destination: String) {
            self.from = from
            self.destination = destination
        }

        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            let stacked = textSize.isAccessibilitySize
            let layout =
                stacked
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(spacing: 8))
            layout {
                Text(verbatim: from)
                if stacked {
                    Image(systemName: "arrow.down").accessibilityHidden(true)
                } else {
                    HStack(spacing: 0) {
                        Circle().frame(width: 6, height: 6)
                        Rectangle().frame(minWidth: 16, maxWidth: 44, maxHeight: 1)
                        Image(systemName: "chevron.forward").font(Font.allo(.footnote, weight: .medium)).padding(
                            .leading, -4)
                    }
                    .foregroundStyle(Lumen.secondaryInk)
                    .accessibilityHidden(true)
                }
                Text(verbatim: destination)
            }
            .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
            .fixedSize(horizontal: false, vertical: true).accessibilityHidden(true)
        }
    }
#endif
