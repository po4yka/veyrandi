#if os(iOS)
    import SwiftUI

    /// Keeps a page in one centred column at a regular width (DESIGN.md section 11). The margin is part of the safe
    /// area, so a list or a scroll view keeps its background and scroll gestures across the whole page.
    struct NativeReadableColumn: ViewModifier {
        nonisolated static let pageWidth: CGFloat = 720
        nonisolated static let askAIWidth: CGFloat = 640
        nonisolated static let recordWidth: CGFloat = 600

        let width: CGFloat
        @Environment(\.horizontalSizeClass) private var widthClass
        @State private var available: CGFloat = 0

        func body(content: Content) -> some View {
            content
                .safeAreaPadding(.horizontal, widthClass == .regular ? max(0, (available - width) / 2) : 0)
                .onGeometryChange(for: CGFloat.self) {
                    $0.size.width
                } action: {
                    available = $0
                }
        }
    }

    extension ShellRoute {
        /// The column of the page. Nil lets the page fill the window, like the map of the Places report.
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
