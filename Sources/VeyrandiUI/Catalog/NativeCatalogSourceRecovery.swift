#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    struct NativeCatalogSourceRecovery: View {
        @Binding var source: FinancialEngineRead?
        @Environment(NativeLedgerSession.self) private var ledger
        var body: some View {
            Text.shell("Catalog could not be opened. Try again.")
            Button {
                Task {
                    await ledger.load(); source = ledger.financialRead
                }
            } label: {
                Text.shell("Retry")
            }
            .buttonStyle(.actionCapsule).disabled(ledger.isLoading || ledger.isSaving)
            .accessibilityIdentifier("native.catalog.reload")
        }
    }
#endif
