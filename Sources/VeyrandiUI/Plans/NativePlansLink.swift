#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativePlansLink: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeLifeSession) private var life

        private var count: Int? {
            life?.book?.plans.count { !$0.archived && $0.status != .completed && $0.status != .cancelled }
        }

        var body: some View {
            if life != nil {
                NavigationLink(value: ShellRoute.plans(root: .planning, spaceID: ledger.spaceID.rawValue)) {
                    NativePlanningLinkLabel(title: "Plans", symbol: "map", count: count) {}
                }
                .accessibilityIdentifier("native.plans.open")
            }
        }
    }
#endif
