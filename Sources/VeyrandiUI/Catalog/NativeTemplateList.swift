#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeTemplateList: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.locale) private var locale
        @State private var editor: NativeCatalogEditorRoute?
        var body: some View {
            LumenList {
                Section { Text(verbatim: shell.space.name) }
                if let book = ledger.book {
                    if book.catalog.templates.isEmpty { Text.shell("No templates in this space yet.") }
                    ForEach(book.catalog.templates, id: \.id) { value in
                        NavigationLink {
                            NativeTemplateDetails(id: value.id)
                        } label: {
                            NativeTemplateRow(value: value)
                        }.accessibilityIdentifier("native.templates.item.\(value.id.rawValue.uuidString)")
                    }
                    Button {
                        editor = .init(template: nil, locale: locale)
                    } label: {
                        Text.shell("Add a template")
                    }
                    .buttonStyle(.actionCapsule).accessibilityIdentifier("native.templates.new")
                    .nativeWriteControl()
                    Text.shell("A template fills a new record. You confirm each record.")
                } else {
                    Text.shell("Could not load records")
                    Button {
                        Task { await ledger.load() }
                    } label: {
                        Text.shell("Retry")
                    }
                }
            }
            .navigationTitle(Text.shell("Templates")).toolbarTitleDisplayMode(.inline)
            .sheet(item: $editor) { NativeCatalogEditor(route: $0) }
            .accessibilityIdentifier("native.templates.list")
        }
    }

    private struct NativeTemplateRow: View {
        let value: EntryTemplate
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        var body: some View {
            VStack(alignment: .leading) {
                if hidden {
                    Text.shell("Template")
                } else {
                    Text(verbatim: value.name)
                    HStack {
                        Text.shell(value.candidate.purpose == .income ? "Income" : "Expense")
                        Text(verbatim: value.currency.code)
                    }.foregroundStyle(Lumen.secondaryInk)
                    if let amount = value.candidate.amount {
                        Text(verbatim: Localizer(locale: locale).money(amount)).monospacedDigit()
                    } else {
                        Text.shell("Not set")
                    }
                }
                if !value.metadata.state.isActive { Text.shell("Archived") }
            }.frame(minHeight: 44, alignment: .leading)
        }
    }

    private struct NativeTemplateDetails: View {
        let id: EntityID<EntryTemplate>
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @State private var editor: NativeCatalogEditorRoute?
        @State private var using: EntryTemplate?
        var body: some View {
            LumenForm {
                if let value = ledger.book?.catalog.templates.first(where: { $0.id == id }) {
                    if !hidden { Text(verbatim: value.name) }
                    NativeTemplateCommandContent(value: value)
                    Text.shell(value.metadata.state.isActive ? "Active" : "Archived")
                    Button {
                        using = value
                    } label: {
                        Text.shell("Use now")
                    }
                    .buttonStyle(.actionCapsule).disabled(!value.metadata.state.isActive)
                    .accessibilityIdentifier("native.templates.use").nativeWriteControl()
                    Button {
                        editor = .init(template: value, locale: locale)
                    } label: {
                        Text.shell("Edit")
                    }
                    .buttonStyle(.actionCapsule).accessibilityIdentifier("native.templates.edit")
                    .nativeWriteControl()
                    Text.shell("A template fills a new record. You confirm each record.")
                } else {
                    Text.shell("Unavailable").lumenOpenRows()
                }
            }
            .navigationTitle(Text.shell("Template")).toolbarTitleDisplayMode(.inline)
            .sheet(item: $editor) { NativeCatalogEditor(route: $0) }
            .nativeAddSheet(
                isPresented: Binding(get: { using != nil }, set: { if !$0 { using = nil } }),
                initial: using.map { .template($0) })
        }
    }
#endif
