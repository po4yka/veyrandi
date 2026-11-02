#if os(iOS)
    import SwiftUI

    /// Uses native scroll insets once, after keyboard and footer layout reach the scroll view.
    enum NativeBudgetInputViewport {
        nonisolated static func frame(containerSize: CGSize, contentInsets: EdgeInsets) -> CGRect? {
            guard containerSize.width > 0, containerSize.height > 0,
                [
                    containerSize.width, containerSize.height, contentInsets.top, contentInsets.leading,
                    contentInsets.bottom, contentInsets.trailing,
                ].allSatisfy(\.isFinite)
            else { return nil }
            let viewport = CGRect(
                x: contentInsets.leading, y: contentInsets.top,
                width: containerSize.width - contentInsets.leading - contentInsets.trailing,
                height: containerSize.height - contentInsets.top - contentInsets.bottom)
            guard viewport.size.width > 0, viewport.size.height > 0,
                [viewport.minX, viewport.minY, viewport.maxX, viewport.maxY].allSatisfy(\.isFinite)
            else { return nil }
            return viewport
        }
    }
#endif
