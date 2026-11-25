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
        @State private var templateEditor: NativeCatalogEditorRoute?
        @State private var removing = false
        @State private var metadataEditing = false
        @State private var duplicating = false
        @State private var field: NativeRecordFieldSheet.Field?
        @State private var refunding = false
        @State private var splitting = false
        @State private var undoingSplit = false
        @State private var depositOpen: EntityID<LedgerEvent>?
        @State private var settlementEditing = false
        @State private var removal: NativeAttachmentRemoval?
        @State private var reviewing: NativeReviewablePurchase?
        @Environment(\.nativePurchases) private var purchases
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @Environment(\.nativeBookWritable) private var writable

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
            .lumenPage()
            .navigationTitle(Text.shell("Record"))
            .toolbarTitleDisplayMode(.inline)
        }

        private func content(_ event: LedgerEvent) -> some View {
            // DESIGN.md section 6: the record and its classification first; the destructive action last.
            List {
                Group {
                    Section {
                        NativeTransactionRow(event: event, markForm: .lead)
                            .accessibilityIdentifier("native.transaction.summary")
                            .modifier(NativeRecordAuthorLoad(event: event.id))
                        NativeRecordAuthorRow(event: event.id)
                    }
                    recordContext(event)
                    NativeRecordPurchaseSection(event: event, reviewing: $reviewing)
                    NativeRecordOccurrencesSection(event: event.id)
                    NativeRecordLinksSection(event: event) { depositOpen = $0 }
                    NativeTransactionAttachments(event: event.id) { removal = $0 }
                    movementsSection(event)
                    trashSection
                }
                .lumenListRows()
            }
            .accessibilityIdentifier("native.transaction.detail")
            .sheet(item: $reviewing) { purchase in
                if let purchases { NativePurchaseReviewSheet(session: purchases, purchase: purchase) }
            }
            .toolbar {
                if writable {
                    ToolbarItem(placement: .confirmationAction) { editButton(event) }
                    ToolbarItem(placement: .primaryAction) { moreMenu(event) }
                }
            }
            .sheet(isPresented: $removing) {
                NativeRecordReviewSheet(action: .trash([.init(spaceID: .init(spaceID), id: .init(eventID))])) {
                    removing = false
                    dismiss()
                }
            }
            .nativeAddSheet(isPresented: $editing, initial: .edit(event))
            .nativeAddSheet(isPresented: $duplicating, initial: .duplicate(event))
            .sheet(item: $templateEditor) { NativeCatalogEditor(route: $0) }
            .sheet(item: $field) { NativeRecordFieldSheet(event: event, field: $0) }
            .sheet(isPresented: $refunding) { NativeRecordRefundSheet(purchase: event) }
            .sheet(isPresented: $splitting) { NativeRecordSplitEditor(event: event) }
            .sheet(isPresented: $undoingSplit) { NativeRecordUndoSplitSheet(event: event) }
            .sheet(isPresented: depositPresented) {
                if let depositOpen { NativeDepositSheet(depositID: depositOpen) }
            }
            .sheet(isPresented: $settlementEditing) { settlementSheet(event) }
            .sheet(isPresented: $metadataEditing) { metadataSheet(event) }
            .nativeAttachmentRemovalQuestion($removal)
        }

        private func movementsSection(_ event: LedgerEvent) -> some View {
            Section {
                ForEach(event.movements, id: \.id) { movement in
                    NativeTransactionMovement(movement: movement)
                }
            } header: {
                Text.shell("Account movements").foregroundStyle(Lumen.secondaryInk)
            }
        }

        private var trashSection: some View {
            Section {
                Button(role: .destructive) {
                    removing = true
                } label: {
                    Text.shell("Move to Trash")
                }
                .accessibilityIdentifier("native.transaction.trash").nativeWriteControl()
            }
        }

        private func counterparty(_ component: EventComponent) -> Counterparty? {
            guard let ref = component.counterparty else { return nil }
            return ledger.book?.catalog.counterparties.first { $0.id == ref.id }
        }

        /// Distinct names in record order; a reference without a catalog entry is left out.
        private func names(_ ids: [UUID], in names: [(id: UUID, name: String)]) -> String? {
            var seen = Set<UUID>()
            let values = ids.filter { seen.insert($0).inserted }.compactMap { id in names.first { $0.id == id }?.name }
            return values.isEmpty ? nil : values.formatted(.list(type: .and).locale(locale))
        }

        @ViewBuilder private func classification(_ event: LedgerEvent) -> some View {
            let catalog = ledger.book?.catalog
            let category = names(
                event.content.classifications.compactMap { $0.category?.id.rawValue },
                in: catalog?.categories.map { ($0.id.rawValue, $0.name) } ?? [])
            let tags = names(
                event.content.tagLinks.map(\.tag.id.rawValue), in: catalog?.tags.map { ($0.id.rawValue, $0.name) } ?? []
            )
            let actions = NativeRecordMoreActions(event: event, hidden: hidden)
            if actions.category, writable {
                Button {
                    field = .category
                } label: {
                    LabeledContent {
                        Group {
                            if let category { Text(verbatim: category) } else { Text.shell("Uncategorized") }
                        }
                        .foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Category")
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("native.transaction.category")
            } else if let category {
                LabeledContent {
                    Text(verbatim: category).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Category")
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.transaction.category")
            }
            tagsRow(tags, catalogHasTags: catalog?.tags.isEmpty == false)
        }

        private func recordContext(_ event: LedgerEvent) -> some View {
            Section {
                if !hidden {
                    classification(event)
                    ForEach(event.components, id: \.id) { component in
                        if let payee = counterparty(component) {
                            LabeledContent {
                                Text(verbatim: payee.name).foregroundStyle(Lumen.secondaryInk)
                            } label: {
                                Text.shell("Payee")
                            }
                            .accessibilityElement(children: .combine)
                            .accessibilityIdentifier("native.transaction.counterparty")
                        }
                    }
                    NativeRecordLocationRow(event: event)
                    LabeledContent {
                        Text.shell(
                            event.content.annotations.excludedFromReports
                                ? "Excluded from reports" : "Included in reports"
                        )
                        .foregroundStyle(Lumen.secondaryInk)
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
                .nativeWriteControl()
            }
        }

    }

    extension NativeTransactionDetail {
        /// A return or a retention keeps its purpose, deposit, account and currency when it is corrected.
        private func settlement(_ event: LedgerEvent) -> (kind: NativeDepositSettlementKind, deposit: LedgerEvent)? {
            guard let book = ledger.book, event.content.annotations.settles != nil,
                let deposit = NativeDeposit.source(of: event, in: book)
            else { return nil }
            return (event.components.contains { $0.purpose == .depositReturn } ? .returned : .retained, deposit)
        }

        @ViewBuilder private func settlementSheet(_ event: LedgerEvent) -> some View {
            if let settlement = settlement(event), let money = event.components.first?.amount {
                NavigationStack {
                    NativeDepositSettlementForm(
                        kind: settlement.kind, deposit: settlement.deposit, replacing: event,
                        amount: hidden ? "" : NativeOverviewInputText.number(money.amount, locale: locale),
                        date: NativeFinancialDay.display(event.dates.financialDate) ?? Date(),
                        ownsSheet: true
                    )
                }
            }
        }

        /// The metadata form, or a closable notice when the record has no component or read to edit.
        @ViewBuilder private func metadataSheet(_ event: LedgerEvent) -> some View {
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

        /// A record that the simple form cannot represent offers neither action.
        @ViewBuilder private func moreMenu(_ event: LedgerEvent) -> some View {
            let actions = NativeRecordMoreActions(event: event, hidden: hidden)
            let pdf = hidden ? nil : ledger.book.map { NativePDFDocument.record(event, book: $0, locale: locale) }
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
                        menuItem("Split", symbol: "list.bullet", identifier: "native.transaction.split.open") {
                            splitting = true
                        }
                    }
                    if actions.undoSplit {
                        menuItem(
                            "Undo split", symbol: "arrow.uturn.backward", identifier: "native.transaction.split.undo"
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
                        Text.shell("More")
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

        @ViewBuilder private func editButton(_ event: LedgerEvent) -> some View {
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

        private var depositPresented: Binding<Bool> {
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
            ledger.book.flatMap { try? NativeTemplateSeed.template(from: event, in: $0, at: Date()) }
        }
    }

    extension NativeTransactionDetail {
        /// A Viewer sees the tags as text; a person who can write opens the tag list.
        @ViewBuilder private func tagsRow(_ tags: String?, catalogHasTags: Bool) -> some View {
            if !writable, let tags {
                LabeledContent {
                    Text(verbatim: tags).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Tags")
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.transaction.tags")
            } else if writable, tags != nil || catalogHasTags {
                Button {
                    field = .tags
                } label: {
                    LabeledContent {
                        Group {
                            if let tags { Text(verbatim: tags) } else { Text.shell("None") }
                        }
                        .foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Tags")
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("native.transaction.tags")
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
                        .foregroundStyle(Lumen.secondaryInk)
                        .accessibilityLabel(Text.shell("Amounts are hidden"))
                } else {
                    Text(verbatim: Localizer(locale: locale).money(movement.amount, signed: true)).monospacedDigit()
                        .foregroundStyle(Lumen.secondaryInk)
                }
            } label: {
                Text(verbatim: accountName)
            }
        }
    }
#endif
