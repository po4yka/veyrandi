#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    /// The row that opens the Subscription costs page from the Planning Subscriptions section and from the Overview
    /// Subscriptions block. Its caption names the horizon of the page, the next 12 months. The caller shows the row
    /// only when at least one subscription exists. The route carries the root of the stack that holds the row, so the
    /// page and the subscriptions it opens stay in that stack.
    struct NativeSubscriptionCostsLink: View {
        let root: RootDestination
        @Environment(NativeLedgerSession.self) private var ledger

        var body: some View {
            NavigationLink(value: ShellRoute.subscriptionCosts(root: root, spaceID: ledger.spaceID.rawValue)) {
                VStack(alignment: .leading, spacing: 2) {
                    Text.shell("Subscription costs")
                    Text.shell("Next 12 months").font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                }
            }
            .accessibilityIdentifier("native.subscription.costs")
        }
    }
#endif
