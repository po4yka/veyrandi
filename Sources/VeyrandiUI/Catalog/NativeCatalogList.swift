#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCatalogList: View {
        @Environment(ShellState.self) private var state
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.locale) private var locale
        @State private var editor: NativeCatalogEditorRoute?
        @State private var order: NativeCatalogOrderRoute?

        var body: some View {
            LumenList {
                Section {
                    Text(verbatim: state.space.name)
                }
                categories
                tags
            }
            .navigationTitle(Text.shell("Categories and tags"))
            .toolbarTitleDisplayMode(.inline)
            .sheet(item: $editor) { NativeCatalogEditor(route: $0) }
            .sheet(item: $order) { NativeCatalogOrderReview(ids: $0.ids) }
            .accessibilityIdentifier("native.catalog.list")
        }

        private var categories: some View {
            Section {
                ForEach(ledger.book?.catalog.categories ?? [], id: \.id) { value in
                    Button {
                        editor = .init(category: value, locale: locale)
                    } label: {
                        row(value.name, archived: value.metadata.state == .archived)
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
                    editor = .init(category: nil, locale: locale)
                } label: {
                    Text.shell("Add a category")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.catalog.category.new").nativeWriteControl()
            } header: {
                let title = Text.shell("Categories").foregroundStyle(Color.primary)
                if !hidden, (ledger.book?.catalog.categories.count ?? 0) > 1 {
                    let edit = EditButton().buttonStyle(.actionCapsule)
                    ViewThatFits(in: .horizontal) {
                        HStack {
                            title
                            Spacer()
                            edit
                        }
                        VStack(alignment: .leading) {
                            title
                            edit
                        }
                    }
                } else {
                    title
                }
            }

        }

        private var tags: some View {
            Section {
                ForEach(ledger.book?.catalog.tags ?? [], id: \.id) { value in
                    Button {
                        editor = .init(tag: value, locale: locale)
                    } label: {
                        row(value.name, archived: value.metadata.state == .archived)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("native.catalog.tag.\(value.id.rawValue.uuidString)")
                }
                Button {
                    editor = .init(tag: nil, locale: locale)
                } label: {
                    Text.shell("Add a tag")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.catalog.tag.new").nativeWriteControl()
            } header: {
                Text.shell("Tags").foregroundStyle(Color.primary)
            }
        }

        private func row(_ name: String, archived: Bool) -> some View {
            HStack {
                if textSize.isAccessibilitySize {
                    VStack(alignment: .leading) {
                        label(name)
                        if archived { Text.shell("Archived") }
                    }
                    Spacer()
                } else {
                    label(name)
                    Spacer()
                    if archived { Text.shell("Archived") }
                }
                Image(systemName: "chevron.forward").font(Font.allo(.footnote)).accessibilityHidden(true)
            }
            .frame(minHeight: 44).contentShape(Rectangle())
        }

        @ViewBuilder private func label(_ name: String) -> some View {
            Text(verbatim: NativeNameMask.name(name, hidden: hidden))
        }
    }

    private struct NativeCatalogOrderRoute: Identifiable {
        let id = UUID()
        let ids: [EntityID<VeyrandiCore.Category>]
    }
#endif
