#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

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
                        .buttonStyle(.actionCapsule)
                        .accessibilityIdentifier("native.transaction.deposit")
                    }
                }
            }
        }

        private var partMeaning: NativeFigure.Meaning {
            event.components.contains { $0.purpose == .income } ? .income : .cost
        }

        private func refundParts(_ part: ClassificationSplit) -> Result<[NativeLifeTimePart], any Error>? {
            guard event.components.contains(where: { $0.id == part.component.id && $0.purpose == .refund }) else {
                return nil
            }
            return Result { try ledger.lifeTimeRefunds.parts(split: part, date: event.dates.financialDate) }
        }

        private func parts(_ book: LedgerBook) -> some View {
            Section {
                ForEach(event.content.classifications, id: \.id) { part in
                    LabeledContent {
                        NativeFigureAmount(
                            money: part.amount, day: event.dates.financialDate, meaning: partMeaning,
                            parts: refundParts(part)
                        )
                        .foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        if let name = book.catalog.categories.first(where: { $0.id == part.category?.id })?.name {
                            Text(verbatim: name)
                        } else {
                            Text.shell("No category")
                        }
                        if let note = part.note { Text(verbatim: note) }
                    }
                    .accessibilityElement(children: .combine)
                }
                ForEach(NativeRecordSplit.transferParts(of: event), id: \.id) { part in
                    LabeledContent {
                        NativeFigureAmount(money: part.amount, day: event.dates.financialDate, meaning: .level)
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
                    if !hidden, let net = NativePurchaseRefund.remainingIfAvailable(of: event, in: book) {
                        LabeledContent {
                            Text(verbatim: Localizer(locale: locale).money(net.isNegative ? net.negated() : net))
                                .monospacedDigit().fittedFigure()
                                .foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            Text.shell(net.isNegative ? "Over-refund" : "Net")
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
            let targets = Set(event.content.annotations.refundLinks.compactMap { $0.purchase?.id })
            let purchases = book.events.filter { candidate in
                candidate.metadata.state.isActive
                    && (candidate.id == event.content.annotations.settles?.id
                        || candidate.components.contains { targets.contains($0.id) })
            }
            if event.components.contains(where: { $0.purpose == .refund }), !purchases.isEmpty {
                Section {
                    ForEach(purchases, id: \.id) { purchase in
                        Button {
                            open(purchase)
                        } label: {
                            NativeTransactionRow(event: purchase)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("native.transaction.purchase")
                    }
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
