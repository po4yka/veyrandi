#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct NativeSettingsLinkLabel<Value: View>: View {
        let title: String.LocalizationValue
        let symbol: String
        @ViewBuilder let value: Value
        @Environment(\.dynamicTypeSize) private var textSize
        @ScaledMetric(relativeTo: .body) private var size: CGFloat = 18

        var body: some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
            HStack(spacing: 12) {
                if !textSize.isAccessibilitySize {
                    Image(systemName: symbol).font(.system(size: size)).foregroundStyle(Lumen.secondaryInk)
                        .frame(width: 30).accessibilityHidden(true)
                }
                layout {
                    LumenWords(title).frame(maxWidth: .infinity, alignment: .leading)
                    value.foregroundStyle(Lumen.secondaryInk).monospacedDigit().layoutPriority(1)
                }
            }
        }
    }
#endif
