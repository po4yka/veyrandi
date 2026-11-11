#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeEntryCategoryPicker: View {
        let entry: NativeEntrySession
        @Environment(\.amountsHidden) private var hidden
        private var entryCategories: [VeyrandiCore.Category] {
            // A transfer can classify its fee, which is an expense.
            let kind = entry.draft?.kind ?? .expense
            let purpose: ComponentPurpose = kind == .transfer ? .expense : kind.purpose
            return entry.ledger.book?.catalog.categories.filter {
                $0.metadata.state.isActive
                    && $0.applicability.permits(
                        purpose, direction: kind.isIncoming ? .incoming : .outgoing)
            } ?? []
        }
        private var unavailableCategory: ScopedReference<VeyrandiCore.Category>? {
            guard let retained = entry.draft?.category,
                !entryCategories.contains(where: { $0.id == retained.id })
            else { return nil }
            return retained
        }
        private var retainedArchivedCategory: VeyrandiCore.Category? {
            guard let draft = entry.draft, let book = entry.ledger.book, let original = draft.original,
                book.events.contains(original), let reference = draft.category,
                reference.spaceID == book.spaceID,
                let split = original.content.classifications.first, split.category == reference,
                let component = original.components.first(where: { $0.id == split.component.id }),
                let category = book.catalog.categories.first(where: { $0.id == reference.id }),
                category.metadata.state == .archived,
                category.applicability.permits(
                    component.purpose,
                    direction: draft.kind.isIncoming ? .incoming : .outgoing)
            else { return nil }
            return category
        }
        private var categoryBinding: Binding<ScopedReference<VeyrandiCore.Category>?> {
            .init(
                get: { entry.draft?.category },
                set: { value in
                    entry.updateInput {
                        $0.category = value
                    }
                })
        }
        var body: some View {
            Group {
                if hidden {
                    LabeledContent {
                        Text.shell("Amounts are hidden")
                    } label: {
                        Text.shell("Category")
                    }
                } else {
                    NativeEntryCategoryChipRow(entry: entry)
                    Picker(selection: categoryBinding) {
                        Text.shell("No category").tag(Optional<ScopedReference<VeyrandiCore.Category>>.none)
                        if let retained = unavailableCategory {
                            if let archived = retainedArchivedCategory {
                                Text.shell("Archived category · \(archived.name)")
                                    .tag(Optional(retained)).disabled(true)
                            } else {
                                Text.shell("Unavailable category").tag(Optional(retained)).disabled(true)
                            }
                        }
                        ForEach(entryCategories, id: \.id) { category in
                            Text(verbatim: category.name).tag(
                                Optional(
                                    ScopedReference<VeyrandiCore.Category>(
                                        spaceID: entry.ledger.spaceID, id: category.id)))
                        }
                    } label: {
                        Text.shell("All categories")
                    }
                    .accessibilityIdentifier("native.entry.category")
                    if retainedArchivedCategory != nil {
                        Text.shell(
                            "The original category is archived. Keep it for this record or choose an active category."
                        )
                        .font(.footnote).foregroundStyle(.secondary)
                        .accessibilityIdentifier("native.entry.category.archived")
                    }
                }
            }
        }

    }
#endif
