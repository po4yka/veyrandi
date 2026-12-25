#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeTransactionDetail {
        var event: LedgerEvent? {
            guard ledger.spaceID.rawValue == spaceID, let event = ledger.book?.event(id: .init(eventID)),
                event.metadata.state.isActive
            else { return nil }
            return event
        }

        private func settlement(_ event: LedgerEvent) -> (kind: NativeDepositSettlementKind, deposit: LedgerEvent)? {
            guard let book = ledger.book, event.content.annotations.settles != nil,
                let deposit = NativeDeposit.source(of: event, in: book)
            else { return nil }
            return (event.components.contains { $0.purpose == .depositReturn } ? .returned : .retained, deposit)
        }

        @ViewBuilder func settlementSheet(_ event: LedgerEvent) -> some View {
            if let settlement = settlement(event), let money = event.components.first?.amount {
                NavigationStack {
                    NativeDepositSettlementForm(
                        kind: settlement.kind, deposit: settlement.deposit, replacing: event,
                        amount: hidden ? "" : NativeOverviewInputText.number(money.amount, locale: locale),
                        date: NativeFinancialDay.display(event.dates.financialDate) ?? ledger.now(),
                        ownsSheet: true
                    )
                }
            }
        }

        @ViewBuilder func metadataSheet(_ event: LedgerEvent) -> some View {
            if let read = ledger.financialRead, let component = event.components.first {
                NativeRecordMetadataForm(event: event, read: read, component: component)
            } else {
                NavigationStack {
                    ContentUnavailableView {
                        Label {
                            Text.shell("This record is no longer available.")
                        } icon: {
                            Image(systemName: "exclamationmark.circle")
                        }
                    }
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(role: .close) { metadataEditing = false }
                                .accessibilityIdentifier("native.transaction.metadata.close")
                        }
                    }
                }
            }
        }

        @ViewBuilder func moreMenu(_ event: LedgerEvent) -> some View {
            let actions = NativeRecordMoreActions(event: event, hidden: hidden)
            let request = hidden ? nil : exportScope.request
            let pdf = request.map { NativePDFDocument.record(event.id, request: $0, locale: locale) }
            if actions.any || pdf != nil {
                Menu {
                    if actions.category {
                        menuItem("Change category", symbol: "tag", identifier: "native.transaction.more.category") {
                            field = .category
                        }
                    }
                    if actions.duplicate {
                        menuItem("Duplicate", symbol: "doc.on.doc", identifier: "native.transaction.duplicate") {
                            duplicating = true
                        }
                    }
                    saveAsTemplateButton(event)
                    if actions.refund {
                        menuItem(
                            "Record a refund", symbol: "arrow.uturn.backward", identifier: "native.transaction.refund"
                        ) { refunding = true }
                    }
                    if actions.split {
                        menuItem(
                            "Split", symbol: "arrow.triangle.branch", identifier: "native.transaction.split.open"
                        ) { splitting = true }
                    }
                    if actions.undoSplit {
                        menuItem(
                            "Undo split", symbol: "arrow.triangle.merge", identifier: "native.transaction.split.undo"
                        ) { undoingSplit = true }
                    }
                    if let pdf {
                        ShareLink(item: pdf, preview: SharePreview(pdf.title)) {
                            Label {
                                Text.shell("Create PDF")
                            } icon: {
                                Image(systemName: "doc.richtext")
                            }
                        }
                        .accessibilityIdentifier("native.transaction.pdf")
                    }
                } label: {
                    Label {
                        Text.shell("Record actions")
                    } icon: {
                        Image(systemName: "ellipsis")
                    }
                }
                .accessibilityIdentifier("native.transaction.more")
            }
        }

        private func menuItem(
            _ title: LocalizedStringKey, symbol: String, identifier: String, action: @escaping () -> Void
        ) -> some View {
            Button(action: action) {
                Label {
                    Text.shell(title)
                } icon: {
                    Image(systemName: symbol)
                }
            }
            .accessibilityIdentifier(identifier)
        }

        @ViewBuilder func editButton(_ event: LedgerEvent) -> some View {
            if NativeRecordActions.canEdit(event) {
                Button {
                    editing = true
                } label: {
                    Text.shell("Edit")
                }
                .accessibilityIdentifier("native.transaction.edit")
            } else if settlement(event) != nil {
                Button {
                    settlementEditing = true
                } label: {
                    Text.shell("Edit")
                }
                .accessibilityIdentifier("native.transaction.edit")
            }
        }

        var depositPresented: Binding<Bool> {
            Binding(get: { depositOpen != nil }, set: { if !$0 { depositOpen = nil } })
        }

        @ViewBuilder private func saveAsTemplateButton(_ event: LedgerEvent) -> some View {
            if let seed = templateSeed(event) {
                Button {
                    templateEditor = .init(prefill: seed, locale: locale)
                } label: {
                    Label {
                        Text.shell("Save as template")
                    } icon: {
                        Image(systemName: "square.on.square")
                    }
                }
                .accessibilityIdentifier("native.transaction.saveTemplate")
            }
        }

        private func templateSeed(_ event: LedgerEvent) -> EntryTemplate? {
            ledger.book.flatMap { NativeTemplateSeed.templateIfAvailable(from: event, in: $0, at: ledger.now()) }
        }
    }

#endif
