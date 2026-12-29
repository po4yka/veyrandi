#if os(iOS)
    import SwiftUI

    struct NativeNoRecords: View {
        var title: LocalizedStringKey = "No matching records"
        var symbol = "magnifyingglass"
        @Environment(\.verticalSizeClass) private var verticalSizeClass
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            ContentUnavailableView {
                if verticalSizeClass == .compact && textSize.isAccessibilitySize {
                    Text.shell(title)
                } else {
                    Label {
                        Text.shell(title)
                    } icon: {
                        Image(systemName: symbol)
                    }
                }
            }
        }
    }
#endif
