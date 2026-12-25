#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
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
        @State private var held = false

        var body: some View {
            let use = NativeCatalogUse(ledger.book)
            LumenList {
                Section {
                    Text(verbatim: state.space.name)
                    if !use.categories.isEmpty {
                        NativeCatalogPalette(
                            categories: ledger.book?.catalog.categories ?? [], use: use,
                            held: held)
                    }
                }
                categories(use)
                tags(use)
            }
            .navigationTitle(Text.shell("Categories and tags"))
            .toolbarTitleDisplayMode(.inline)
            .onChange(of: editor != nil || order != nil) { if $1 { held = true } }
            .sheet(item: $editor, onDismiss: release) { NativeCatalogEditor(route: $0) }
            .sheet(item: $order, onDismiss: release) { NativeCatalogOrderReview(ids: $0.ids) }
            .accessibilityIdentifier("native.catalog.list")
        }

        private func release() { held = false }

        private func categories(_ use: NativeCatalogUse) -> some View {
            Section {
                ForEach(ledger.book?.catalog.categories ?? [], id: \.id) { value in
                    Button {
                        editor = .init(category: value, locale: locale)
                    } label: {
                        row(
                            value.name, archived: value.metadata.state == .archived,
                            records: use.categories[value.id] ?? 0, identity: .of(value))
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

        private func tags(_ use: NativeCatalogUse) -> some View {
            Section {
                ForEach(ledger.book?.catalog.tags ?? [], id: \.id) { value in
                    Button {
                        editor = .init(tag: value, locale: locale)
                    } label: {
                        row(
                            value.name, archived: value.metadata.state == .archived, records: use.tags[value.id] ?? 0)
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

        private func row(
            _ name: String, archived: Bool, records: Int, identity: NativeEntityIdentity? = nil
        ) -> some View {
            HStack(spacing: 12) {
                if let identity {
                    NativeEntityMark(identity: identity, form: .disc, discSize: 32).opacity(archived ? 0.5 : 1)
                }
                let layout =
                    textSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(spacing: 12))
                layout {
                    Text(verbatim: NativeNameMask.name(name, hidden: hidden))
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Group {
                        if archived {
                            Text.shell("Archived")
                        } else if records > 0 {
                            Text.shell("\(records) records").monospacedDigit()
                        }
                    }
                    .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                }
                Image(systemName: "chevron.forward").font(Font.allo(.footnote)).accessibilityHidden(true)
            }
            .frame(minHeight: 44).contentShape(Rectangle())
        }
    }

    private struct NativeCatalogOrderRoute: Identifiable {
        let id = UUID()
        let ids: [EntityID<VeyrandiCore.Category>]
    }
#endif
