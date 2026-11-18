#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Reverses a recorded checkout with a reason: the linked expense moves to Trash through one reviewed command,
    /// then the list keeps the reason and opens again.
    struct NativeShoppingReverseSheet: View {
        let session: NativeLifeSession
        let list: NativeShoppingList
        let checkout: NativeShoppingCheckout
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @State private var reason = ""
        @State private var prepared: (command: LedgerCommand, basis: CalculationReadBasis)?
        @State private var operationID = UUID()
        @State private var busy = false
        @State private var unknown = false
        @State private var error: LocalizedStringKey?
        @AccessibilityFocusState private var errorFocused: Bool

        var body: some View {
            NavigationStack {
                Form {
                    Section {
                        NativeLifeMoneyRow(
                            title: "Reverse checkout", value: checkout.amount, identifier: "native.life.reverse.amount")
                        TextField(text: $reason, axis: .vertical) { Text.shell("Correction reason") }
                            .disabled(prepared != nil)
                            .accessibilityIdentifier("native.life.reverse.reason")
                    } footer: {
                        Text.shell("The linked expense moves to Trash. The list keeps the reason.")
                    }
                    if let error {
                        Text.shell(error).foregroundStyle(Color("OverviewNegative", bundle: .module))
                            .accessibilityFocused($errorFocused)
                            .accessibilityIdentifier("native.life.reverse.error")
                    }
                    Section {
                        NativeLifePrimaryButton(
                            title: "Reverse checkout", role: .destructive, identifier: "native.life.reverse.confirm"
                        ) {
                            Task { await reverse() }
                        }
                        .disabled(busy || ledger.isSaving || ledger.isLoading || session.isSaving)
                    }
                }
                .navigationTitle(Text.shell("Reverse checkout"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            Task { await close() }
                        } label: {
                            Text.shell("Cancel")
                        }
                        .disabled(busy || unknown)
                    }
                }
                .onChange(of: error) { _, new in errorFocused = new != nil }
            }
            // A kept trash command is released by Cancel, so the sheet does not close around it.
            .interactiveDismissDisabled(busy || unknown || prepared != nil)
        }

        /// Releases the trash command that a failed save kept, so it does not stay in Unfinished changes with no
        /// sheet behind it. A command that the ledger accepted after all, or whose outcome is unknown, keeps the
        /// sheet open: Reverse checkout then finishes from the receipt.
        private func close() async {
            guard !busy else { return }
            if let prepared {
                busy = true
                defer { busy = false }
                switch await ledger.releaseUnsaved(prepared.command, expectedBasis: prepared.basis) {
                case .discarded: break
                case .saved:
                    unknown = false
                    error = "The linked expense is in Trash. Reverse the checkout to finish."
                    return
                case .blocked:
                    unknown = true
                    return
                }
            }
            dismiss()
        }

        private func reverse() async {
            guard !busy else { return }
            guard let text = DomainText.label(reason, maximumLength: 200) else {
                error = "Enter a correction reason."
                return
            }
            busy = true
            defer { busy = false }
            error = nil
            // Without a ledger read the expense cannot be checked, and the checkout must not be marked reversed.
            guard let book = ledger.book else {
                error = "Could not save"
                return
            }
            let active = book.events.first { $0.id == checkout.eventID }?.metadata.state.isActive ?? false
            if active || prepared != nil {
                guard await trash() else { return }
            }
            let reversed = await session.update {
                try $0.reverseCheckout(checkout.id, listID: list.id, reason: text, at: Date())
            }
            if reversed { dismiss() } else { error = "Could not save" }
        }

        /// Commits the retained trash command, preparing it once.
        private func trash() async -> Bool {
            if prepared == nil {
                guard let read = ledger.financialRead,
                    let command = try? NativeRecordActions.trash(
                        [.init(spaceID: ledger.spaceID, id: checkout.eventID)], book: read.ledger,
                        deviceID: ledger.deviceID, operationID: operationID, at: Date())
                else {
                    error = "Checkout is unavailable."
                    return false
                }
                prepared = (command, read.basis)
            }
            guard let prepared else { return false }
            if await ledger.commit(prepared.command, expectedBasis: prepared.basis, at: Date()) {
                unknown = false
                return true
            }
            unknown = ledger.failure == .unknownOutcome
            error =
                switch ledger.failure {
                case .unknownOutcome: "The outcome is unknown. Retry the original operation to check its receipt."
                case .conflict: "The records changed. Close this review and check the current records."
                default: "The records were not changed. Your review is kept. Retry the original operation."
                }
            return false
        }
    }
#endif
