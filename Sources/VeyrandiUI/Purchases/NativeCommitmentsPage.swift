#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeCommitmentsPage: View {
        @Environment(\.nativePurchases) private var purchases
        @State private var sheet: NativePurchaseSheet?

        var body: some View {
            LumenList {
                if let purchases, purchases.loaded {
                    NativeCommitmentsSection(session: purchases, present: { sheet = $0 }, titled: false)
                    if purchases.failed {
                        Text.shell("Could not save. Your last change was not kept. Try again.")
                            .accessibilityIdentifier("native.settings.commitments.failed")
                    }
                } else if purchases?.failed == true {
                    Text.shell("Purchase decisions are unavailable.")
                } else {
                    LumenWaitRows()
                }
            }
            .navigationTitle(Text.shell("Spending rules"))
            .toolbarTitleDisplayMode(.inline)
            .sheet(item: $sheet) { sheet in
                if let purchases, case .commitment(let commitment) = sheet {
                    NativeCommitmentForm(session: purchases, original: commitment)
                }
            }
            .accessibilityIdentifier("native.settings.commitments.page")
        }
    }
#endif
