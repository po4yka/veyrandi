#if os(iOS)
    import SwiftUI

    /// The Overview root. It shows the empty state until the Overview feature exists.
    struct OverviewRoot: View {
        var body: some View {
            RootEmptyState(destination: .overview)
                .rootChrome(for: .overview)
        }
    }
#endif
