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
        @State private var metadataEditing = false
        @Environment(\.amountsHidden) private var hidden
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
                Section {
                    NativeTransactionRow(event: event).accessibilityIdentifier("native.transaction.summary")
                }
                recordContext(event)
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
            .sheet(isPresented: $editing) { AddSheet(initial: .edit(event)) }
            .sheet(isPresented: $metadataEditing) {
                if let read = ledger.financialRead, let component = event.components.first {
                    NativeRecordMetadataForm(event: event, read: read, component: component)
                }
            }
        }

        private func counterparty(_ component: EventComponent) -> Counterparty? {
            guard let ref = component.counterparty else { return nil }
            return ledger.book?.catalog.counterparties.first { $0.id == ref.id }
        }

        private func recordContext(_ event: LedgerEvent) -> some View {
            Section {
                if !hidden {
                    ForEach(event.components, id: \.id) { component in
                        if let payee = counterparty(component) {
                            LabeledContent {
                                Text(verbatim: payee.name)
                            } label: {
                                Text.shell("Payee")
                            }
                            .accessibilityElement(children: .combine)
                            .accessibilityIdentifier("native.transaction.counterparty")
                        }
                    }
                    LabeledContent {
                        Text.shell(
                            event.content.annotations.excludedFromReports
                                ? "Excluded from reports" : "Included in reports")
                    } label: {
                        Text.shell("Reports")
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.transaction.reportInclusion")
                }
                Button {
                    metadataEditing = true
                } label: {
                    Text.shell("Payee and note")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.transaction.metadata")
            }
        }

    }

    private struct NativeTransactionMovement: View {
        let movement: AccountMovement
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        private var accountName: String {
            guard let book = ledger.book else { return Localizer(locale: locale)("Unavailable") }
            return
                (try? NativeAccountUnitLabel.text(
                    for: movement.accountUnit, in: book, hidden: hidden, locale: locale))
                ?? Localizer(locale: locale)("Unavailable")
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
