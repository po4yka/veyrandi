#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeEntrySession {
        var entryCategories: [VeyrandiCore.Category] {
            let kind = draft?.kind ?? .expense
            let purpose: ComponentPurpose = kind == .transfer ? .expense : kind.purpose
            return book?.catalog.categories.filter {
                $0.metadata.state.isActive
                    && $0.applicability.permits(
                        purpose, direction: kind.isIncoming ? .incoming : .outgoing)
            } ?? []
        }
        var unavailableCategory: ScopedReference<VeyrandiCore.Category>? {
            guard let retained = draft?.category,
                !entryCategories.contains(where: { $0.id == retained.id })
            else { return nil }
            return retained
        }
        var retainedArchivedCategory: VeyrandiCore.Category? {
            guard let draft, let book, let original = draft.original,
                book.events.contains(original), let reference = draft.category,
                reference.spaceID == book.spaceID,
                let split = original.content.classifications.first, split.category == reference,
                let component = original.components.first(where: { $0.id == split.component.id }),
                let category = book.catalog.categories.first(where: { $0.id == reference.id }),
                category.metadata.state == .archived,
                category.applicability.permits(
                    draft.kind == .transfer ? .expense : draft.kind.purpose,
                    direction: draft.kind.isIncoming ? .incoming : .outgoing),
                category.applicability.permits(
                    component.purpose,
                    direction: draft.kind.isIncoming ? .incoming : .outgoing)
            else { return nil }
            return category
        }
        var categoryNeedsReview: Bool { unavailableCategory != nil && retainedArchivedCategory == nil }
    }

    struct NativeEntryCategoryPicker: View {
        let entry: NativeEntrySession
        @Environment(\.amountsHidden) private var hidden
        var body: some View {
            Group {
                if hidden {
                    LabeledContent {
                        Text.shell("Amounts are hidden").foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Category")
                    }
                } else {
                    NativeEntryCategoryChipRow(entry: entry)
                    NavigationLink {
                        NativeCategoryChoiceList(
                            categories: entry.entryCategories, selection: entry.draft?.category,
                            income: entry.draft?.kind == .income
                        ) { value in
                            entry.updateInput { $0.category = value }
                        }
                    } label: {
                        LabeledContent {
                            selectionLabel.foregroundStyle(Lumen.secondaryInk)
                                .fixedSize(horizontal: false, vertical: true)
                        } label: {
                            Text.shell("All categories")
                        }
                    }
                    .accessibilityIdentifier("native.entry.category")
                    if entry.retainedArchivedCategory != nil {
                        Text.shell(
                            "The original category is archived. Keep it for this record or choose an active category."
                        )
                        .font(.footnote).foregroundStyle(Lumen.secondaryInk)
                        .accessibilityIdentifier("native.entry.category.archived")
                    }
                }
            }
            if entry.categoryNeedsReview {
                Text.shell("Choose another category for this record type or clear the category.")
                    .font(.footnote).fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("native.entry.category.conflict").id("native.entry.category.conflict")
                Button {
                    entry.updateInput { $0.category = nil }
                } label: {
                    Text.shell("No category")
                }
                .accessibilityIdentifier("native.entry.category.clear")
            }
        }

        private var selectionLabel: Text {
            if let archived = entry.retainedArchivedCategory {
                return Text.shell("Archived category · \(archived.name)")
            }
            if let retained = entry.unavailableCategory {
                if let name = entry.book?.catalog.categories.first(where: { $0.id == retained.id })?.name {
                    return Text(verbatim: name)
                }
                return Text.shell("Unavailable category")
            }
            if let category = entry.entryCategories.first(where: { $0.id == entry.draft?.category?.id }) {
                return Text(verbatim: category.name)
            }
            return Text.shell("No category")
        }
    }

#endif
