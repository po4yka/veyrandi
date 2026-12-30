#if os(iOS)
    import SwiftUI

    struct NativeOverviewShadowScroll: ViewModifier {
        private static let chart = "native.overview.chart.shadow"
        let shown: Bool
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var whole = true

        func body(content: Content) -> some View {
            ScrollViewReader { proxy in
                content.id(Self.chart)
                    .onScrollVisibilityChange(threshold: 0.98) { whole = $0 }
                    .onChange(of: shown) { _, shown in
                        guard shown, !whole else { return }
                        withAnimation(reduceMotion ? nil : Motion.settle()) {
                            proxy.scrollTo(Self.chart, anchor: .center)
                        }
                    }
            }
        }
    }
#endif
