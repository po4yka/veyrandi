#if os(iOS)
    import SwiftUI

    /// Accepted account balances are available as soon as local setup is committed.
    struct OverviewRoot: View {
        var body: some View {
            NativeAccountList(root: .overview) { EmptyView() }
                .rootChrome(for: .overview)
        }
    }
#endif
