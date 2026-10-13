#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeTransactionDetail: View {
        let spaceID: UUID
        let eventID: UUID
        @Environment(NativeLedgerSession.self) private var ledger
        @State private var editing = false
        @State private var removing = false
        @Environment(\.dismiss) private var dismiss

        private var event: LedgerEvent? {
            guard ledger.spaceID.rawValue == spaceID else { return nil }
            return ledger.book?.events.first { $0.id.rawValue == eventID && $0.metadata.state.isActive }
        }

        var body: some View {
            Group {
                if let event {
                    content(event)
                } else {
                    ContentUnavailableView {
                        Label {
                            Text.shell("This record is no longer available.")
                        } icon: {
                            Image(systemName: "exclamationmark.circle")
                        }
                    }
                }
            }
            .navigationTitle(Text.shell("Record"))
            .toolbarTitleDisplayMode(.inline)
        }

        private func content(_ event: LedgerEvent) -> some View {
            List {
                Section {
                    Button(role: .destructive) {
                        removing = true
                    } label: {
                        Text.shell("Move to Trash")
                    }
                    .accessibilityIdentifier("native.transaction.trash")
                }
                Section { NativeTransactionRow(event: event) }
                Section {
                    ForEach(event.movements, id: \.id) { movement in
                        NativeTransactionMovement(movement: movement)
                    }
                } header: {
                    Text.shell("Account movements")
                }
            }
            .accessibilityIdentifier("native.transaction.detail")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        editing = true
                    } label: {
                        Text.shell("Edit")
                    }
                    .accessibilityIdentifier("native.transaction.edit")
                }
            }
            .sheet(isPresented: $removing) {
                NativeRecordReviewSheet(action: .trash([.init(spaceID: .init(spaceID), id: .init(eventID))])) {
                    removing = false
                    dismiss()
                }
            }
            .sheet(isPresented: $editing) { AddSheet(initialEvent: event) }
        }

    }

    private struct NativeTransactionMovement: View {
        let movement: AccountMovement
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        private var accountName: String {
            let unit = ledger.book?.units.first { $0.id == movement.accountUnit.id }
            return ledger.book?.accounts.first { $0.id == unit?.account.id }?.name ?? movement.amount.currency.code
        }

        var body: some View {
            LabeledContent {
                if hidden {
                    Text(HeroFigure.parts(for: .hidden(movement.amount.currency), locale: locale))
                        .accessibilityLabel(Text.shell("Amounts are hidden"))
                } else {
                    Text(verbatim: Localizer(locale: locale).money(movement.amount, signed: true)).monospacedDigit()
                }
            } label: {
                Text(verbatim: accountName)
            }
        }
    }
#endif
