#if os(iOS)
    import SwiftUI

    extension EnvironmentValues {
        @Entry var nativeReadableInset: CGFloat = 0
        @Entry var nativeRootColumns = false
    }

    struct NativeReadableColumn: ViewModifier {
        nonisolated static let pageWidth: CGFloat = 720
        nonisolated static let askAIWidth: CGFloat = 640
        nonisolated static let recordWidth: CGFloat = 600

        let width: CGFloat
        var columns = false
        @Environment(\.horizontalSizeClass) private var widthClass
        @Environment(\.dynamicTypeSize) private var textSize
        @State private var available: CGFloat = 0

        func body(content: Content) -> some View {
            let split = columns && widthClass == .regular && Self.fitsColumns(available, textSize: textSize)
            let inset = widthClass == .regular && !split ? max(0, (available - width) / 2) : 0
            content
                .environment(\.nativeReadableInset, inset)
                .environment(\.nativeRootColumns, split)
                .safeAreaPadding(.horizontal, inset)
                .onGeometryChange(for: CGFloat.self) {
                    $0.size.width
                } action: {
                    available = $0
                }
        }

        nonisolated static func fitsColumns(_ width: CGFloat, textSize: DynamicTypeSize) -> Bool {
            guard !textSize.isAccessibilitySize else { return false }
            let column: CGFloat = textSize >= .xxLarge ? 456 : 380
            return width - 2 * 20 >= 2 * column + 20
        }
    }

    extension ShellRoute {
        var readableWidth: CGFloat? {
            switch self {
            case .analytics(.askAI): NativeReadableColumn.askAIWidth
            case .analytics(.places): nil
            case .transactionEvent, .trashedRecord: NativeReadableColumn.recordWidth
            default: NativeReadableColumn.pageWidth
            }
        }
    }
#endif
