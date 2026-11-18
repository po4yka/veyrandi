#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Category and Tags in place on the record page. The chosen value is saved at once.
    struct NativeRecordFieldSheet: View {
        enum Field: String, Identifiable {
            case category, tags
            var id: String { rawValue }
        }
        let event: LedgerEvent
        let field: Field
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @State private var commit = NativeRecordCommit()
        @State private var tags: Set<ScopedReference<VeyrandiCore.Tag>>

        init(event: LedgerEvent, field: Field) {
            self.event = event
            self.field = field
            _tags = State(initialValue: event.eventTags)
        }

        var body: some View {
            NavigationStack {
                List {
                    NativeRecordCommitFailure(commit: commit) {
                        // Tags can change after a failed save; Retry then sends the tags that the list shows now.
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
                .navigationTitle(Text.shell(field == .category ? "Category" : "Tags"))
                .toolbarTitleDisplayMode(.inline)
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
            // A refused save leaves no kept review after the form closes.
            .onDisappear { Task { await commit.release(ledger: ledger) } }
        }

        private var current: ScopedReference<VeyrandiCore.Category>? {
            event.content.classifications.first?.category
        }

        private var categories: some View {
            Group {
                row(selected: current == nil, name: nil, identifier: "none") { save(.category(nil)) }
                ForEach(available, id: \.id) { value in
                    row(selected: current?.id == value.id, name: value.name, identifier: value.name) {
                        save(.category(.init(spaceID: value.metadata.spaceID, id: value.id)))
                    }
                }
            }
            .disabled(commit.locked)
        }

        private var available: [VeyrandiCore.Category] {
            guard let purpose = event.components.first?.purpose else { return [] }
            return ledger.book?.catalog.activeCategories(for: purpose) ?? []
        }

        private func row(
            selected: Bool, name: String?, identifier: String, action: @escaping () -> Void
        ) -> some View {
            Button(action: action) {
                HStack {
                    if let name { Text(verbatim: name) } else { Text.shell("Uncategorized") }
                    Spacer(minLength: 8)
                    if selected { Image(systemName: "checkmark").accessibilityHidden(true) }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(selected ? .isSelected : [])
            .accessibilityIdentifier("native.record.category.\(identifier)")
        }

        /// The active tags, and an archived tag of this record so that it can be removed.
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
                    Text(verbatim: tag.name)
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
            if accepted { dismiss() }
        }
    }
#endif
