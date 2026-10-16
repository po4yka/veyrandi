#if os(iOS)
    import SwiftUI

    /// Dated reports resolve their exact totals and source records from the accepted local ledger.
    struct AnalyticsRoot: View {
        @Environment(\.nativeRootHeader) private var rootHeader
        var body: some View {
            List {
                if let rootHeader { rootHeader }
                NativeCashFlowPanel(root: .analytics)
            }
            .rootChrome(for: .analytics)
        }
    }
#endif
