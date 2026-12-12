#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeTransactionDetail: View {
        let spaceID: UUID
        let eventID: UUID
        @Environment(NativeLedgerSession.self) var ledger
        @State var editing = false
        @State var templateEditor: NativeCatalogEditorRoute?
        @State private var removing = false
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
        @Environment(\.nativeBookWritable) private var writable
        @Environment(\.nativeDevicePreferences) private var devicePreferences

        var event: LedgerEvent? {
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
                    NativeTransactionAttachments(event: event.id, now: ledger.now, confirmRemoval: { removal = $0 })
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
                    NativeTransactionMovement(movement: movement, event: event)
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
                Button {
                    field = .category
                } label: {
                    HStack {
                        LabeledContent {
                            Group {
                                if let category { Text(verbatim: category) } else { Text.shell("Uncategorized") }
                            }
                            .foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            Text.shell("Category")
                        }
                        Image(systemName: "chevron.forward").font(.footnote.weight(.medium))
                            .foregroundStyle(Lumen.secondaryInk).accessibilityHidden(true)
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
                Button {
                    field = .tags
                } label: {
                    HStack {
                        LabeledContent {
                            Group {
                                if let tags { Text(verbatim: tags) } else { Text.shell("None") }
                            }
                            .foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            Text.shell("Tags")
                        }
                        Image(systemName: "chevron.forward").font(.footnote.weight(.medium))
                            .foregroundStyle(Lumen.secondaryInk).accessibilityHidden(true)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("native.transaction.tags")
            }
        }
    }
#endif
