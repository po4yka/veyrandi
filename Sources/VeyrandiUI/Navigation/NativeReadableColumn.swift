#if os(iOS)
    import SwiftUI

    extension EnvironmentValues {
        @Entry var nativeReadableInset: CGFloat = 0
    }

    struct NativeReadableColumn: ViewModifier {
        nonisolated static let pageWidth: CGFloat = 720
        nonisolated static let askAIWidth: CGFloat = 640
        nonisolated static let recordWidth: CGFloat = 600

        let width: CGFloat
        @Environment(\.horizontalSizeClass) private var widthClass
        @State private var available: CGFloat = 0

        func body(content: Content) -> some View {
            let inset = widthClass == .regular ? max(0, (available - width) / 2) : 0
            content
                .environment(\.nativeReadableInset, inset)
                .safeAreaPadding(.horizontal, inset)
                .onGeometryChange(for: CGFloat.self) {
                    $0.size.width
                } action: {
                    available = $0
                }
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
