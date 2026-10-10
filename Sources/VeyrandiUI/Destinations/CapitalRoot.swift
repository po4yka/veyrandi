#if os(iOS)
    import SwiftUI

    /// The Capital root. It shows the empty state until the Capital feature exists.
    struct CapitalRoot: View {
        var body: some View {
            RootEmptyState(destination: .capital)
                .rootChrome(for: .capital)
        }
    }
#endif
