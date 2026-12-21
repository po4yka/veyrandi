#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    struct NativeSubscriptionCostsLink: View {
        let root: RootDestination
        @Environment(NativeLedgerSession.self) private var ledger

        var body: some View {
            NavigationLink(value: ShellRoute.subscriptionCosts(root: root, spaceID: ledger.spaceID.rawValue)) {
                VStack(alignment: .leading, spacing: 2) {
                    Text.shell("Subscription costs")
                    Text.shell("Next 12 months").font(Font.allo(.footnote)).foregroundStyle(
                        OverviewColors.secondaryLabel)
                }
            }
            .accessibilityIdentifier("native.subscription.costs")
        }
    }
#endif
