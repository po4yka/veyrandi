#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiCore

    struct NativeCatalogList: View {
        @Environment(ShellState.self) private var state
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dynamicTypeSize) private var textSize
        @State private var editor: NativeCatalogEditorRoute?
        @State private var order: NativeCatalogOrderRoute?

        var body: some View {
            List {
                Section {
                    Text(verbatim: state.space.name)
                }
                categories
                tags
            }
            .navigationTitle(Text.shell("Categories and tags"))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                if !hidden, (ledger.book?.catalog.categories.count ?? 0) > 1 { EditButton() }
            }
            .sheet(item: $editor) { NativeCatalogEditor(route: $0) }
            .sheet(item: $order) { NativeCatalogOrderReview(ids: $0.ids) }
            .accessibilityIdentifier("native.catalog.list")
        }

        private var categories: some View {
            Section {
                ForEach(ledger.book?.catalog.categories ?? [], id: \.id) { value in
                    Button {
                        editor = .init(category: value)
                    } label: {
                        row(value.name, archived: value.metadata.state == .archived, generic: "Category")
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("native.catalog.category.\(value.id.rawValue.uuidString)")
                }
                .onMove { source, destination in
                    var ids = ledger.book?.catalog.categories.map(\.id) ?? []
                    ids.move(fromOffsets: source, toOffset: destination)
                    order = .init(ids: ids)
                }
                .moveDisabled(hidden)
                Button {
                    editor = .init(category: nil)
                } label: {
                    Text.shell("Add a category")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.catalog.category.new")
            } header: {
                Text.shell("Categories")
            }

        }

        private var tags: some View {
            Section {
                ForEach(ledger.book?.catalog.tags ?? [], id: \.id) { value in
                    Button {
                        editor = .init(tag: value)
                    } label: {
                        row(value.name, archived: value.metadata.state == .archived, generic: "Tag")
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("native.catalog.tag.\(value.id.rawValue.uuidString)")
                }
                Button {
                    editor = .init(tag: nil)
                } label: {
                    Text.shell("Add a tag")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.catalog.tag.new")
            } header: {
                Text.shell("Tags")
            }
        }

        private func row(_ name: String, archived: Bool, generic: LocalizedStringKey) -> some View {
            HStack {
                if textSize.isAccessibilitySize {
                    VStack(alignment: .leading) {
                        label(name, generic: generic)
                        if archived { Text.shell("Archived") }
                    }
                    Spacer()
                } else {
                    label(name, generic: generic)
                    Spacer()
                    if archived { Text.shell("Archived") }
                }
                Image(systemName: "chevron.forward").font(.caption).accessibilityHidden(true)
            }
            .frame(minHeight: 44).contentShape(Rectangle())
        }

        @ViewBuilder private func label(_ name: String, generic: LocalizedStringKey) -> some View {
            if hidden { Text.shell(generic) } else { Text(verbatim: name) }
        }
    }

    struct NativeCatalogEditorRoute: Identifiable {
        let id = UUID()
        let isCategory: Bool
        let category: VeyrandiCore.Category?
        let tag: Tag?
        init(category: VeyrandiCore.Category?) { isCategory = true; self.category = category; tag = nil }
        init(tag: Tag?) { isCategory = false; category = nil; self.tag = tag }
    }

    private struct NativeCatalogOrderRoute: Identifiable {
        let id = UUID()
        let ids: [EntityID<VeyrandiCore.Category>]
    }
#endif
