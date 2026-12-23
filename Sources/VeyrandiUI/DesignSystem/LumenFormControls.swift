#if os(iOS)
    import SwiftUI

    private struct LumenSheetTitle: ViewModifier {
        let title: (Localizer) -> String
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.verticalSizeClass) private var heightClass

        func body(content: Content) -> some View {
            let text = title(Localizer(locale: locale))
            let ownRow = textSize.isAccessibilitySize && heightClass != .compact
            content
                .navigationTitle(Text(verbatim: text))
                .toolbarTitleDisplayMode(.inline)
                .toolbar(removing: ownRow ? .title : nil)
                .safeAreaBar(edge: .top, spacing: 0) {
                    if ownRow {
                        LumenWords(verbatim: text)
                            .font(.headline)
                            .dynamicTypeSize(...DynamicTypeSize.accessibility3)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 20)
                            .padding(.bottom, 8)
                            .accessibilityAddTraits(.isHeader)
                    }
                }
        }
    }

    private struct LumenSegmentedPicker: ViewModifier {
        @Environment(\.dynamicTypeSize) private var textSize

        func body(content: Content) -> some View {
            if textSize.isAccessibilitySize {
                content.pickerStyle(.inline)
            } else {
                content.pickerStyle(.segmented)
            }
        }
    }

    struct LumenValuePickers: ViewModifier {
        @Environment(\.dynamicTypeSize) private var textSize

        func body(content: Content) -> some View {
            if textSize.isAccessibilitySize {
                content.pickerStyle(.navigationLink)
            } else {
                content
            }
        }
    }

    extension View {
        func lumenSheetTitle(_ key: String.LocalizationValue) -> some View {
            modifier(LumenSheetTitle { $0(key) })
        }

        func lumenSheetTitle(verbatim text: String) -> some View {
            modifier(LumenSheetTitle { _ in text })
        }

        func lumenSegmentedPicker() -> some View {
            modifier(LumenSegmentedPicker())
        }
    }
#endif
