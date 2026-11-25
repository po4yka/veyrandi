#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativePlansLink: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeLifeSession) private var life

        var body: some View {
            if life != nil {
                Section {
                    NavigationLink(value: ShellRoute.plans(root: .planning, spaceID: ledger.spaceID.rawValue)) {
                        Text.shell("Plans")
                    }
                    .accessibilityIdentifier("native.plans.open")
                }
            }
        }
    }
#endif
