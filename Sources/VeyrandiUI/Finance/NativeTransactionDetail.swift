#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeTransactionDetail: View {
        var exportScope = NativeRecordExportScope()
        let spaceID: UUID
        let eventID: UUID
        @Environment(NativeLedgerSession.self) var ledger
        @State var editing = false
        @State var templateEditor: NativeCatalogEditorRoute?
        @State private var removing = false
        @State private var departingID: UUID?
        @State var metadataEditing = false
        @State var duplicating = false
        @State var field: NativeRecordFieldSheet.Field?
        @State var refunding = false
        @State var splitting = false
        @State var undoingSplit = false
        @State var depositOpen: EntityID<LedgerEvent>?
        @State var settlementEditing = false
        @State private var removal: NativeAttachmentRemoval?
        @State private var reviewing: NativeReviewablePurchase?
        @Environment(\.nativePurchases) private var purchases
        @Environment(\.amountsHidden) var hidden
        @Environment(\.locale) var locale
        @Environment(\.dismiss) private var dismiss
        @Environment(NativeRecordUndoNotice.self) private var undoNotice: NativeRecordUndoNotice?
        @Environment(\.nativeBookWritable) private var writable
        @Environment(\.nativeDevicePreferences) private var devicePreferences

        private var departingEvent: LedgerEvent? {
            guard departingID == eventID, ledger.spaceID.rawValue == spaceID else { return nil }
            return ledger.book?.event(id: .init(eventID))
        }

        var body: some View {
            Group {
                if let row = event ?? departingEvent {
                    content(row).lumenPending(!row.metadata.state.isActive, mask: false)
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
            .focusedSceneValue(\.recordCommands, event.flatMap { recordCommands($0) })
        }

        func content(_ event: LedgerEvent) -> some View {
            List {
                Group {
                    Section {
                        NativeTransactionRow(event: event, markForm: .lead)
                            .accessibilityIdentifier("native.transaction.summary")
                            .modifier(NativeRecordAuthorLoad(event: event.id))
                        NativeRecordAuthorRow(event: event.id)
                        NativeRecordOriginRow(origin: event.origin)
                    }
                    NativeRecordLifeTimeSection(event: event)
                    recordContext(event)
                    NativeRecordPurchaseSection(event: event, reviewing: $reviewing)
                    NativeRecordOccurrencesSection(event: event.id)
                    NativeRecordLinksSection(event: event) { depositOpen = $0 }
                    NativeTransactionAttachments(owner: .event(event.id), now: ledger.now) { removal = $0 }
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
                    departingID = eventID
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

        private func recordCommands(_ event: LedgerEvent) -> NativeRecordCommands? {
            let busy =
                editing || removing || duplicating || metadataEditing || refunding || splitting || undoingSplit
                || settlementEditing || templateEditor != nil || field != nil || depositOpen != nil
                || removal != nil || reviewing != nil
            guard writable, !busy, event.metadata.state.isActive else { return nil }
            return NativeRecordCommands(
                edit: NativeRecordActions.canEdit(event) ? { editing = true } : nil, trash: moveToTrash)
        }

        private func moveToTrash() {
            Task {
                let record = ScopedReference<LedgerEvent>(spaceID: .init(spaceID), id: .init(eventID))
                if await NativeRecordTrash.atOnce(record, at: ledger.now(), ledger: ledger, undo: undoNotice) {
                    departingID = eventID
                    dismiss()
                } else {
                    removing = true
                }
            }
        }

        private func movementsSection(_ event: LedgerEvent) -> some View {
            Section {
                ForEach(event.movements, id: \.id) { movement in
                    NativeTransactionMovement(movement: movement, event: event)
                }
            } header: {
                Text.shell("Account movements").foregroundStyle(Lumen.secondaryInk)
            }
        }

        private var trashSection: some View {
            Section {
                Button(role: .destructive, action: moveToTrash) {
                    Text.shell("Move to Trash")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.transaction.trash").nativeWriteControl()
            }
        }

    }

    extension NativeTransactionDetail {
        private func counterparty(_ component: EventComponent) -> Counterparty? {
            guard let ref = component.counterparty else { return nil }
            return ledger.book?.catalog.counterparties.first { $0.id == ref.id }
        }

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
                NativeRecordFieldRow(
                    title: "Category", value: category, placeholder: "No category",
                    identifier: "native.transaction.category"
                ) { field = .category }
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

        private func reportInclusion(_ event: LedgerEvent) -> Text {
            if event.content.annotations.excludedFromReports { return Text.shell("Excluded from reports") }
            if event.origin?.imported != nil, !devicePreferences.includesImportedHistory {
                return Text.shell("Excluded from analytics")
            }
            return Text.shell("Included in reports")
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
                                Text.shell(component.purpose == .income ? "Payer" : "Payee")
                            }
                            .accessibilityElement(children: .combine)
                            .accessibilityIdentifier("native.transaction.counterparty")
                        }
                    }
                    NativeRecordLocationRow(event: event)
                    LabeledContent {
                        reportInclusion(event).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Reports")
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.transaction.reportInclusion")
                }
                Button {
                    metadataEditing = true
                } label: {
                    Text.shell(
                        !hidden && event.components.first?.purpose == .income ? "Payer and note" : "Payee and note")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.transaction.metadata")
                .nativeWriteControl()
            }
        }

    }

    extension NativeTransactionDetail {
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
                NativeRecordFieldRow(
                    title: "Tags", value: tags, placeholder: "None", identifier: "native.transaction.tags"
                ) { field = .tags }
            }
        }
    }

    extension FocusedValues {
        @Entry var recordCommands: NativeRecordCommands?
    }

    struct NativeRecordCommands {
        let edit: (() -> Void)?
        let trash: () -> Void
    }
#endif
