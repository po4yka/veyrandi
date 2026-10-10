#if os(iOS)
    import SwiftUI

    /// The Analytics root. It shows the empty state until the Analytics feature exists.
    struct AnalyticsRoot: View {
        var body: some View {
            RootEmptyState(destination: .analytics)
                .rootChrome(for: .analytics)
        }
    }
#endif
