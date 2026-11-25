#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The links of a record: the parts of a split, the refunds of a purchase with its net, the purchase of a refund,
    /// and the deposit of a deposit record.
    struct NativeRecordLinksSection: View {
        let event: LedgerEvent
        let openDeposit: (EntityID<LedgerEvent>) -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.inRecordPane) private var inRecordPane

        var body: some View {
            if let book = ledger.book {
                if NativeRecordSplit.isSplit(event), !hidden { parts(book) }
                refunds(book)
                purchase(book)
                if let deposit = NativeDeposit.source(of: event, in: book) {
                    Section {
                        Button {
                            openDeposit(deposit.id)
                        } label: {
                            Text.shell("Refundable deposit")
                        }
                        .accessibilityIdentifier("native.transaction.deposit")
                    }
                }
            }
        }

        private func parts(_ book: LedgerBook) -> some View {
            Section {
                ForEach(event.content.classifications, id: \.id) { part in
                    LabeledContent {
                        Text(verbatim: Localizer(locale: locale).money(part.amount)).monospacedDigit()
                            .foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        if let name = book.catalog.categories.first(where: { $0.id == part.category?.id })?.name {
                            Text(verbatim: name)
                        } else {
                            Text.shell("Uncategorized")
                        }
                        if let note = part.note { Text(verbatim: note) }
                    }
                    .accessibilityElement(children: .combine)
                }
                ForEach(NativeRecordSplit.transferParts(of: event), id: \.id) { part in
                    LabeledContent {
                        Text(verbatim: Localizer(locale: locale).money(part.amount)).monospacedDigit()
                            .foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Transfer to \(destination(of: part, in: book))")
                    }
                    .accessibilityElement(children: .combine)
                }
            } header: {
                Text.shell("Parts").foregroundStyle(Lumen.secondaryInk)
            } footer: {
                Text.shell("To change a part, undo the split first.").foregroundStyle(Lumen.secondaryInk)
            }
            .accessibilityIdentifier("native.transaction.split")
        }

        /// The account that a transfer part reached, as "Name · EUR".
        private func destination(of part: EventComponent, in book: LedgerBook) -> String {
            guard let movement = event.movements.first(where: { $0.component.id == part.id && $0.amount.isPositive }),
                let unit = book.units.first(where: { $0.id == movement.accountUnit.id })
            else { return "" }
            return NativeEntryAccountPresentation.label(
                name: book.accounts.first { $0.id == unit.account.id }?.name ?? "", currency: unit.currency,
                hidden: hidden, locale: locale)
        }

        @ViewBuilder private func refunds(_ book: LedgerBook) -> some View {
            let linked = book.linkedRecords(of: event.id).filter { record in
                record.components.contains { $0.purpose == .refund }
            }
            if !linked.isEmpty {
                Section {
                    ForEach(linked, id: \.id) { refund in
                        Button {
                            open(refund)
                        } label: {
                            NativeTransactionRow(event: refund)
                        }
                        .buttonStyle(.plain)
                    }
                    if !hidden, let net = try? NativePurchaseRefund.remaining(of: event, in: book) {
                        LabeledContent {
                            Text(verbatim: Localizer(locale: locale).money(net)).monospacedDigit()
                                .foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            Text.shell("Net")
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("native.transaction.refundNet")
                    }
                } header: {
                    Text.shell("Refunds").foregroundStyle(Lumen.secondaryInk)
                }
            }
        }

        @ViewBuilder private func purchase(_ book: LedgerBook) -> some View {
            if event.components.contains(where: { $0.purpose == .refund }),
                let source = event.content.annotations.settles,
                let purchase = book.events.first(where: { $0.id == source.id && $0.metadata.state.isActive })
            {
                Section {
                    Button {
                        open(purchase)
                    } label: {
                        NativeTransactionRow(event: purchase)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("native.transaction.purchase")
                } header: {
                    Text.shell("Refund of").foregroundStyle(Lumen.secondaryInk)
                }
            }
        }

        private func open(_ record: LedgerEvent) {
            shell.openLinkedRecord(
                .transactionEvent(
                    root: shell.selection, spaceID: record.metadata.spaceID.rawValue, eventID: record.id.rawValue),
                inRecordPane: inRecordPane)
        }
    }
#endif
