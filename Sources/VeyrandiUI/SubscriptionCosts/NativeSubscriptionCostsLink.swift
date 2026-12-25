#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    struct NativeSubscriptionCostsLink: View {
        let root: RootDestination
        @Environment(NativeLedgerSession.self) private var ledger

        var body: some View {
            NavigationLink(value: ShellRoute.subscriptionCosts(root: root, spaceID: ledger.spaceID.rawValue)) {
                NativePlanningLinkLabel(title: "Subscription costs", symbol: "chart.bar") {
                    Text.shell("Next 12 months")
                }
            }
            .accessibilityIdentifier("native.subscription.costs")
        }
    }
#endif
