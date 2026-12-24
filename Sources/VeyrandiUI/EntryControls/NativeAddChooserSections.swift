#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeAddTemplatesSection: View {
        let entry: NativeEntrySession
        let today: FinancialDate?
        let locale: Locale
        let open: () -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden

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
                                Text(verbatim: NativeNameMask.name(template.name, hidden: hidden))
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

    private struct NativeBankImportLabel: View {
        let spaceID: SpaceID

        var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                Text.shell("Import a bank file")
                NativeBookDestination(spaceID: spaceID, context: .file).font(Font.allo(.subheadline))
            }
        }
    }

    struct NativeAddImportSection: View {
        @Environment(NativeLedgerSession.self) private var ledger
        var identifier = "native.entry.import"
        @State private var importing = false

        var body: some View {
            Section {
                Button {
                    importing = true
                } label: {
                    Label {
                        NativeBankImportLabel(spaceID: ledger.spaceID)
                    } icon: {
                        Image(systemName: "doc.badge.plus")
                    }
                }
                .accessibilityIdentifier(identifier)
                .sheet(isPresented: $importing) { NativeBankImportSheet() }
            }
        }
    }

    struct NativeSettingsImportButton: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @State private var importing = false

        var body: some View {
            Button {
                importing = true
            } label: {
                NativeBankImportLabel(spaceID: ledger.spaceID)
            }
            .disabled(ledger.book == nil)
            .accessibilityIdentifier("native.settings.import").nativeWriteControl()
            .sheet(isPresented: $importing) { NativeBankImportSheet().environment(ledger) }
        }
    }
#endif
