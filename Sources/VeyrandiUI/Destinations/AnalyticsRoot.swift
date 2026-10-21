#if os(iOS)
    import SwiftUI

    /// Dated reports resolve their exact totals and source records from the accepted local ledger.
    struct AnalyticsRoot: View {
        var body: some View {
            List {
                NativeRootHeader()
                NativeCashFlowPanel(root: .analytics)
            }
            .accessibilityIdentifier("native.analytics.results")
            .rootChrome(for: .analytics)
        }
    }
#endif
