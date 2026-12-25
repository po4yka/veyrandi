#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct NativePlanningLinkLabel<Detail: View>: View {
        let title: String.LocalizationValue
        let symbol: String
        var count: Int?
        @ViewBuilder let detail: Detail
        @Environment(\.dynamicTypeSize) private var textSize
        @ScaledMetric(relativeTo: .body) private var size: CGFloat = 18

        var body: some View {
            HStack(spacing: 12) {
                if !textSize.isAccessibilitySize {
                    Image(systemName: symbol).font(.system(size: size)).foregroundStyle(Lumen.secondaryInk)
                        .frame(width: 40).accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 2) {
                    LumenWords(title)
                    detail.font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let count, count > 0 { Text(count, format: .number).foregroundStyle(Lumen.secondaryInk) }
            }
        }
    }
#endif
