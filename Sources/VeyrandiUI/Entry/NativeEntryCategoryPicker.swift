#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeEntryCategoryPicker: View {
        let entry: NativeEntrySession
        @Environment(\.amountsHidden) private var hidden
        private var entryCategories: [VeyrandiCore.Category] {
            let kind = entry.draft?.kind ?? .expense
            let purpose: ComponentPurpose = kind == .transfer ? .expense : kind.purpose
            return entry.book?.catalog.categories.filter {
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
            guard let draft = entry.draft, let book = entry.book, let original = draft.original,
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
                        Text.shell("Amounts are hidden").foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Category")
                    }
                } else {
                    NativeEntryCategoryChipRow(entry: entry)
                    NavigationLink {
                        NativeEntryCategoryList(
                            categories: entryCategories, spaceID: entry.spaceID, selection: categoryBinding)
                    } label: {
                        LabeledContent {
                            selectionLabel.foregroundStyle(Lumen.secondaryInk)
                                .fixedSize(horizontal: false, vertical: true)
                        } label: {
                            Text.shell("All categories")
                        }
                    }
                    .accessibilityIdentifier("native.entry.category")
                    if retainedArchivedCategory != nil {
                        Text.shell(
                            "The original category is archived. Keep it for this record or choose an active category."
                        )
                        .font(.footnote).foregroundStyle(Lumen.secondaryInk)
                        .accessibilityIdentifier("native.entry.category.archived")
                    }
                }
            }
        }

        private var selectionLabel: Text {
            if let archived = retainedArchivedCategory {
                return Text.shell("Archived category · \(archived.name)")
            }
            if unavailableCategory != nil { return Text.shell("Unavailable category") }
            if let category = entryCategories.first(where: { $0.id == entry.draft?.category?.id }) {
                return Text(verbatim: category.name)
            }
            return Text.shell("No category")
        }
    }

    private struct NativeEntryCategoryList: View {
        let categories: [VeyrandiCore.Category]
        let spaceID: SpaceID
        @Binding var selection: ScopedReference<VeyrandiCore.Category>?
        @State private var search = ""
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden

        private var matches: [VeyrandiCore.Category] {
            let term = search.trimmingCharacters(in: .whitespacesAndNewlines)
            return categories.filter { term.isEmpty || $0.name.localizedStandardContains(term) }
        }

        var body: some View {
            LumenList {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else {
                    if search.isEmpty { choice(nil, label: Text.shell("No category")) }
                    let shown = matches
                    if shown.isEmpty, !search.isEmpty { Text.shell("No matching categories") }
                    ForEach(shown, id: \.id) { category in
                        choice(.init(spaceID: spaceID, id: category.id), label: Text(verbatim: category.name))
                    }
                }
            }
            .searchable(text: $search, prompt: Text.shell("Search"))
            .navigationTitle(Text.shell("All categories"))
        }

        private func choice(_ category: ScopedReference<VeyrandiCore.Category>?, label: Text) -> some View {
            Button {
                selection = category
                dismiss()
            } label: {
                HStack {
                    label.foregroundStyle(Color.primary)
                    Spacer()
                    if selection == category { Image(systemName: "checkmark").accessibilityHidden(true) }
                }
                .frame(minHeight: 44).contentShape(.rect)
            }
            .accessibilityAddTraits(selection == category ? .isSelected : [])
        }
    }
#endif
