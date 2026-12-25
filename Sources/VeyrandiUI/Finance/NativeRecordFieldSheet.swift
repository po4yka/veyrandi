#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeRecordFieldSheet: View {
        enum Field: String, Identifiable {
            case category, tags
            var id: String { rawValue }
        }
        let event: LedgerEvent
        let field: Field
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(NativeRecordUndoNotice.self) private var undoNotice: NativeRecordUndoNotice?
        @Environment(\.amountsHidden) private var hidden
        @State private var search = ""
        @State private var commit = NativeRecordCommit()
        @State private var tags: Set<ScopedReference<VeyrandiCore.Tag>>

        init(event: LedgerEvent, field: Field) {
            self.event = event
            self.field = field
            _tags = State(initialValue: event.eventTags)
        }

        var body: some View {
            NavigationStack {
                LumenList {
                    NativeRecordCommitFailure(commit: commit) {
                        if field == .tags {
                            save(.tags(tags))
                        } else {
                            Task { await finish(commit.retry(ledger: ledger)) }
                        }
                    }
                    if commit.rejected {
                        Text.shell("The records changed. Close this review and check the current records.")
                    }
                    switch field {
                    case .category: categories
                    case .tags: tagList
                    }
                }
                .modifier(NativeCatalogSearch(query: $search, enabled: field == .category && !available.isEmpty))
                .lumenSheetTitle(field == .category ? "All categories" : "Tags")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
                        .disabled(commit.locked)
                    }
                    if field == .tags {
                        ToolbarItem(placement: .confirmationAction) {
                            Button {
                                save(.tags(tags))
                            } label: {
                                Text.shell("Save")
                            }
                            .disabled(commit.locked)
                            .accessibilityIdentifier("native.record.tags.save")
                        }
                    }
                }
            }
            .interactiveDismissDisabled(commit.locked)
            .onDisappear { Task { await commit.release(ledger: ledger) } }
        }

        private var current: ScopedReference<VeyrandiCore.Category>? {
            event.content.classifications.first?.category
        }

        private var categories: some View {
            NativeCategoryChoices(
                categories: available, selection: current,
                income: event.components.first?.purpose == .income, search: search
            ) { save(.category($0)) }
            .disabled(commit.locked)
        }

        private var available: [VeyrandiCore.Category] {
            guard let purpose = event.components.first?.purpose else { return [] }
            return ledger.book?.catalog.activeCategories(for: purpose) ?? []
        }

        private var availableTags: [VeyrandiCore.Tag] {
            (ledger.book?.catalog.tags ?? []).filter { tag in
                tag.metadata.state.isActive
                    || event.eventTags.contains(.init(spaceID: tag.metadata.spaceID, id: tag.id))
            }
        }

        private var tagList: some View {
            ForEach(availableTags, id: \.id) { tag in
                let reference = ScopedReference<VeyrandiCore.Tag>(spaceID: tag.metadata.spaceID, id: tag.id)
                Toggle(
                    isOn: Binding(
                        get: { tags.contains(reference) },
                        set: { isOn in
                            if isOn { tags.insert(reference) } else { tags.remove(reference) }
                        })
                ) {
                    Text(verbatim: NativeNameMask.name(tag.name, hidden: hidden))
                }
                .accessibilityIdentifier("native.record.tag.\(tag.name)")
            }
        }

        private func save(_ change: NativeRecordEditChange) {
            Task {
                await finish(
                    commit.submit(ledger: ledger) { read, instant, id in
                        try NativeRecordEdit.prepare(
                            change, records: [.init(spaceID: read.ledger.spaceID, id: event.id)], book: read.ledger,
                            deviceID: ledger.deviceID, operationID: id, at: instant
                        ).command
                    })
            }
        }

        private func finish(_ accepted: Bool) {
            if accepted {
                undoNotice?.postEdit(prior: event, ledger: ledger)
                dismiss()
            }
        }
    }
#endif
