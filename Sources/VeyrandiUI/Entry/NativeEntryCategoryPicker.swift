#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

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
        let conflictVisibility: NativeEntryCauseVisibility
        let choose: () -> Void
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        var body: some View {
            rows.animation(reduceMotion || hidden ? nil : Motion.settle(), value: entry.categoryNeedsReview)
        }

        @ViewBuilder private var rows: some View {
            if entry.categoryNeedsReview {
                VStack(alignment: .leading, spacing: 8) {
                    conflictMessage
                        .font(Font.allo(.body, weight: .medium))
                        .padding(.leading, 12)
                        .overlay(alignment: .leading) {
                            Capsule().fill(Lumen.warning).frame(width: 3)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("native.entry.category.conflict")
                    if !hidden { NativeEntryCategoryChipRow(entry: entry) }
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 8) { repairActions }.fixedSize(horizontal: true, vertical: false)
                        VStack(alignment: .leading, spacing: 4) { repairActions }
                    }
                    .font(Font.allo(.subheadline))
                    .buttonStyle(.actionCapsule)
                }
                .modifier(conflictVisibility)
                .lumenRowID("native.entry.category.conflict")
                .transition(.opacity)
            } else if hidden {
                LabeledContent {
                    Text.shell("Amounts are hidden").foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Category")
                }
            } else {
                NativeEntryCategoryChipRow(entry: entry)
                NativeEntryPageRow(open: choose) {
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
                    .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    .accessibilityIdentifier("native.entry.category.archived")
                }
            }
        }

        private var conflictMessage: Text {
            if !hidden, let retained = entry.unavailableCategory,
                let category = entry.book?.catalog.categories.first(where: { $0.id == retained.id })
            {
                let name = category.name
                if category.metadata.state.isActive {
                    switch entry.draft?.kind {
                    case .income: return Text.shell("“\(name)” isn’t available for income.")
                    case .expense: return Text.shell("“\(name)” isn’t available for expenses.")
                    default: break
                    }
                }
                return Text.shell("“\(name)” isn’t available for this record type.")
            }
            return Text.shell("This category is unavailable.")
        }

        @ViewBuilder private var repairActions: some View {
            if !hidden {
                Button(action: choose) {
                    Text.shell("Replace").fixedSize(horizontal: false, vertical: true)
                }
                .buttonStyle(.actionCapsule)
                .accessibilityLabel(Text.shell("Replace category"))
                .accessibilityIdentifier("native.entry.category")
            }
            Button {
                entry.updateInput { $0.category = nil }
            } label: {
                Text.shell("Remove").fixedSize(horizontal: false, vertical: true)
            }
            .buttonStyle(.actionCapsule)
            .accessibilityLabel(Text.shell("Remove category"))
            .accessibilityIdentifier("native.entry.category.clear")
        }

        private var selectionLabel: Text {
            if let archived = entry.retainedArchivedCategory {
                return Text.shell("Archived category · \(archived.name)")
            }
            if let category = entry.entryCategories.first(where: { $0.id == entry.draft?.category?.id }) {
                return Text(verbatim: category.name)
            }
            return Text.shell("No category")
        }
    }

    struct NativeEntryCategoryChoices: View {
        let entry: NativeEntrySession

        var body: some View {
            NativeCategoryChoiceList(
                categories: entry.entryCategories, selection: entry.draft?.category,
                income: entry.draft?.kind == .income
            ) { value in
                entry.updateInput { $0.category = value }
            }
        }
    }
#endif
