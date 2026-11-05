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
                    NativeRecordCommitFailure(commit: commit) { Task { await finish(commit.retry(ledger: ledger)) } }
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
                        .disabled(commit.failure == .unknownOutcome || commit.saving)
                    }
                    if field == .tags {
                        ToolbarItem(placement: .confirmationAction) {
                            Button {
                                save(.tags(tags))
                            } label: {
                                Text.shell("Save")
                            }
                            .disabled(commit.saving)
                            .accessibilityIdentifier("native.record.tags.save")
                        }
                    }
                }
            }
            .interactiveDismissDisabled(commit.failure == .unknownOutcome || commit.saving)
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
            .disabled(commit.saving)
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

        private var tagList: some View {
            ForEach(ledger.book?.catalog.tags.filter { $0.metadata.state.isActive } ?? [], id: \.id) { tag in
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
