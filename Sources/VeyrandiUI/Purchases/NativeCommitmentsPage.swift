#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Settings › This space › Commitments: the wait and cap rules of this space, the same list as in Purchase
    /// decisions.
    struct NativeCommitmentsPage: View {
        @Environment(\.nativePurchases) private var purchases
        @State private var sheet: NativePurchaseSheet?

        var body: some View {
            List {
                if let purchases, purchases.loaded {
                    NativeCommitmentsSection(session: purchases) { sheet = $0 }
                    // A change that did not save, such as "Cancel change", says so until the next change saves.
                    if purchases.failed {
                        Text.shell("Could not save. Your last change was not kept. Try again.")
                            .accessibilityIdentifier("native.settings.commitments.failed")
                    }
                } else if purchases?.failed == true {
                    Text.shell("Purchase decisions are unavailable.")
                } else {
                    ProgressView()
                }
            }
            .navigationTitle(Text.shell("Commitments"))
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
