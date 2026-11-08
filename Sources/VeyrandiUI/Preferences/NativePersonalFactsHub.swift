#if os(iOS)
    import SwiftUI

    /// Personal facts, opened from Settings › Privacy. The hub holds only parts that work without an
    /// approved statistical series; the comparisons join it when the owner approves one.
    struct NativePersonalFactsHub: View {
        var body: some View {
            Form {
                NavigationLink {
                    NativePurchaseDecisionsPage()
                } label: {
                    Text.shell("Earning and saving equivalents")
                }
                .accessibilityIdentifier("native.personalFacts.equivalents")
            }
            .accessibilityIdentifier("native.personalFacts")
            .navigationTitle(Text.shell("Personal facts")).toolbarTitleDisplayMode(.inline)
            .settingsSheetClose()
        }
    }
#endif
