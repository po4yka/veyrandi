#if os(iOS)
    import SwiftUI

    struct NativePurchaseCheckEntry: View {
        @Environment(\.nativePurchases) private var purchases
        @Environment(ShellState.self) private var shell
        @State private var checking = false

        var body: some View {
            if purchases != nil || shell.selection == .planning {
                Section {
                    if shell.selection == .planning { NativePlanAheadEntries() }
                    if let purchases { check(purchases) }
                } header: {
                    Text.shell("Plan ahead")
                }
            }
        }

        private func check(_ purchases: NativePurchaseSession) -> some View {
            Button {
                checking = true
            } label: {
                Label {
                    Text.shell("Check a purchase")
                } icon: {
                    Image(systemName: "cart")
                }
            }
            .accessibilityIdentifier("native.entry.checkPurchase")
            .sheet(isPresented: $checking) { NativePurchaseCheckForm(session: purchases) }
        }
    }
#endif
