#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeTemplateList: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.locale) private var locale
        @Environment(\.nativeBookWritable) private var writable
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var editor: NativeCatalogEditorRoute?
        @State private var unwritten: EntityID<EntryTemplate>?

        var body: some View {
            LumenList {
                if let book = ledger.book {
                    let templates = book.catalog.templates
                    let recent = writable && templates.isEmpty ? recentSeeds(in: book) : []
                    Section {
                        rows(templates.filter(\.metadata.state.isActive))
                        if writable {
                            Button {
                                open(.init(template: nil, locale: locale))
                            } label: {
                                NativeTemplateBlankRow()
                            }
                            .accessibilityIdentifier("native.templates.new")
                        } else if templates.isEmpty {
                            Text.shell("No templates in this space yet.").lumenOpenRows()
                        }
                    } footer: {
                        if writable, templates.isEmpty, recent.isEmpty { purpose }
                    }
                    if !recent.isEmpty { recentRecords(recent) }
                    let archived = templates.filter { !$0.metadata.state.isActive }
                    if !archived.isEmpty {
                        Section {
                            rows(archived)
                        } header: {
                            Text.shell("Archived")
                        }
                    }
                } else {
                    Group {
                        Text.shell("Could not load records")
                        Button {
                            Task { await ledger.load() }
                        } label: {
                            Text.shell("Retry")
                        }
                    }
                    .lumenOpenRows()
                }
            }
            .navigationTitle(Text.shell("Templates")).navigationSubtitle(Text(verbatim: shell.space.name))
            .toolbarTitleDisplayMode(.inline)
            .sheet(item: $editor, onDismiss: write) { NativeCatalogEditor(route: $0) }
            .accessibilityIdentifier("native.templates.list")
        }

        private func rows(_ templates: [EntryTemplate]) -> some View {
            ForEach(templates, id: \.id) { value in
                NavigationLink {
                    NativeTemplateDetails(id: value.id)
                } label: {
                    NativeTemplateRow(value: value, fill: value.id == unwritten ? 0 : 1)
                }
                .accessibilityIdentifier("native.templates.item.\(value.id.rawValue.uuidString)")
            }
        }

        private var purpose: Text { Text.shell("A template fills a new record. You confirm each record.") }

        private func recentRecords(_ recent: [(event: LedgerEvent, seed: EntryTemplate)]) -> some View {
            Section {
                ForEach(recent, id: \.event.id) { event, seed in
                    Button {
                        open(.init(prefill: seed, locale: locale))
                    } label: {
                        NativeTransactionRow(event: event, showsDate: false).contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("native.templates.recent.\(event.id.rawValue.uuidString)")
                }
            } header: {
                Text.shell("Save as template")
            } footer: {
                purpose
            }
        }

        private func recentSeeds(in book: LedgerBook) -> [(event: LedgerEvent, seed: EntryTemplate)] {
            let now = ledger.now()
            guard let today = ledger.financialDay(now) else { return [] }
            do {
                return try NativeEntryRecentOperation.recent(in: book, asOf: today, kinds: [.expense, .income])
                    .compactMap { operation in
                        NativeTemplateSeed.templateIfAvailable(from: operation.event, in: book, at: now)
                            .map { (operation.event, $0) }
                    }
            } catch {
                NativeFailureLog.record("template recent records", error)
                return []
            }
        }

        private func open(_ route: NativeCatalogEditorRoute) {
            unwritten = .init(route.id)
            editor = route
        }

        private func write() {
            withAnimation(reduceMotion ? Motion.settle(Motion.reduced) : Motion.lumen) { unwritten = nil }
        }
    }

    private struct NativeTemplateDetails: View {
        let id: EntityID<EntryTemplate>
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativePalette) private var palette
        @Environment(\.nativeBookWritable) private var writable
        @Environment(\.locale) private var locale
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var editor: NativeCatalogEditorRoute?
        @State private var using: EntryTemplate?
        @State private var unwritten = false

        private var value: EntryTemplate? { ledger.book?.catalog.templates.first { $0.id == id } }

        var body: some View {
            LumenForm {
                if let value {
                    Section {
                        NativeTemplateRecord(value: value, fill: unwritten ? 0 : 1)
                    } footer: {
                        if !value.metadata.state.isActive {
                            Text.shell("Archived")
                        } else if writable {
                            Text.shell("Opens as a draft with today's date.")
                        }
                    }
                } else {
                    Text.shell("Unavailable").lumenOpenRows()
                }
            }
            .safeAreaInset(edge: .bottom) {
                if writable, let value { useButton(value) }
            }
            .navigationTitle(Text.shell("Template")).toolbarTitleDisplayMode(.inline)
            .toolbar {
                if writable, let value {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            editor = .init(template: value, locale: locale)
                        } label: {
                            Text.shell("Edit")
                        }
                        .accessibilityIdentifier("native.templates.edit")
                    }
                }
            }
            .sheet(item: $editor, onDismiss: write) { route in
                NativeCatalogEditor(route: route) { unwritten = true }
            }
            .nativeAddSheet(
                isPresented: Binding(get: { using != nil }, set: { if !$0 { using = nil } }),
                initial: using.map { .template($0) }
            )
        }

        private func useButton(_ value: EntryTemplate) -> some View {
            Button {
                using = value
            } label: {
                Text.shell("Use now").font(Font.allo(.body, weight: .medium))
                    .foregroundStyle(ShellTint.ink(for: palette)).frame(maxWidth: .infinity, minHeight: 44)
            }
            .lumenPrimaryAction()
            .disabled(!value.metadata.state.isActive)
            .accessibilityIdentifier("native.templates.use")
            .padding()
        }

        private func write() {
            withAnimation(reduceMotion ? Motion.settle(Motion.reduced) : Motion.lumen) { unwritten = false }
        }
    }
#endif
