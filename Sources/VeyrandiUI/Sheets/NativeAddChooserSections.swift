#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The saved templates of the book in the Add chooser. A template opens a prefilled form.
    struct NativeAddTemplatesSection: View {
        let entry: NativeEntrySession
        let today: FinancialDate?
        let locale: Locale
        let open: () -> Void
        @Environment(NativeLedgerSession.self) private var ledger

        private var templates: [EntryTemplate] {
            ledger.book?.catalog.templates.filter { $0.metadata.state.isActive } ?? []
        }

        var body: some View {
            if !templates.isEmpty {
                Section {
                    ForEach(templates, id: \.id) { template in
                        Button {
                            Task {
                                guard let today else { return }
                                await entry.startTemplate(template, date: today, locale: locale)
                                if entry.draft != nil, !entry.saved { open() }
                            }
                        } label: {
                            Label {
                                Text(verbatim: template.name)
                            } icon: {
                                Image(systemName: "square.on.square")
                            }
                        }
                        .accessibilityIdentifier("native.entry.template.\(template.id.rawValue.uuidString)")
                        .disabled(entry.busy || entry.draftReadState != .ready)
                    }
                } header: {
                    Text.shell("Templates")
                }
            }
        }
    }

    /// Import a bank file from Add. The file can name new accounts, so it needs no account first.
    struct NativeAddImportSection: View {
        @State private var importing = false

        var body: some View {
            Section {
                Button {
                    importing = true
                } label: {
                    Label {
                        Text.shell("Import a bank file")
                    } icon: {
                        Image(systemName: "doc.badge.plus")
                    }
                }
                .accessibilityIdentifier("native.entry.import")
                .sheet(isPresented: $importing) { NativeBankImportSheet() }
            }
        }
    }

    /// Settings › Import a bank file.
    struct NativeSettingsImportButton: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @State private var importing = false

        var body: some View {
            Button {
                importing = true
            } label: {
                Text.shell("Import a bank file")
            }
            .disabled(ledger.book == nil)
            .accessibilityIdentifier("native.settings.import").nativeWriteControl()
            .sheet(isPresented: $importing) { NativeBankImportSheet().environment(ledger) }
        }
    }
#endif
