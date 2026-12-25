#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct SettingsSheet: View {
        @Environment(\.nativeRootNotice) private var exampleNotice
        @Environment(ShellState.self) private var state
        @Environment(\.amountsHidden) private var amountsHidden
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeLocalBooksSession) private var localBooks
        @Environment(\.nativeDataExportSession) private var dataExport
        @Environment(\.nativeOverviewContentSession) private var overviewContent
        @Environment(\.nativeAutomaticBackupSession) private var backup
        @Environment(\.nativeAISettingsSession) private var assistant
        @State private var loaded = false
        @State private var pendingReviews = false
        @State private var customizing = false
        @State private var naming: NativeSpaceNameSheet.Kind?

        var body: some View {
            LumenForm {
                if let localBooks {
                    SettingsSpaceHead(session: localBooks, isExample: exampleNotice != nil, naming: $naming)
                }
                exampleNotice.map { item in Section { item.accessibilityIdentifier("native.settings.exampleNotice") } }
                privacyQuickAction
                spaceRows
                personRows
                SettingsEverywhereSections(loaded: loaded)
                help
                Section { SettingsRow(.delete) { NativeDataDeletionLink() }.foregroundStyle(Lumen.overspend) }
            }
            .accessibilityIdentifier("native.settings.form")
            .lumenSheetTitle("Settings")
            .task {
                await backup?.load()
                await assistant?.load()
                loaded = true
            }
            .sheet(isPresented: $pendingReviews) {
                NavigationStack {
                    NativePendingReviews().toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(role: .close) { pendingReviews = false }
                                .accessibilityIdentifier("native.reviews.close")
                        }
                    }
                }
            }
            .sheet(isPresented: $customizing) { NativeOverviewCustomization() }
            .sheet(item: $naming) { kind in
                if let localBooks { NativeSpaceNameSheet(kind: kind, session: localBooks) }
            }
        }

        private var spaceRows: some View {
            Section {
                if hasUnfinishedChanges {
                    SettingsRow(.unfinished) {
                        Button {
                            pendingReviews = true
                        } label: {
                            SettingsActionLabel("Unfinished changes")
                        }
                        .accessibilityIdentifier("native.settings.reviews")
                    }
                }
                SettingsRow(.members) { NativeMembersLink() }
                SettingsLink(.categories, "Categories and tags", id: "catalog") {
                    NativeCatalogList().settingsSheetClose()
                }
                SettingsLink(.payees, "Payees and rules", id: "payees") {
                    NativePayeeRuleList().settingsSheetClose()
                }
                SettingsLink(.rules, "Spending rules", id: "commitments") {
                    NativeCommitmentsPage().settingsSheetClose()
                }
                SettingsLink(.templates, "Templates", id: "templates") {
                    NativeTemplateList().settingsSheetClose()
                }
                if let dataExport {
                    SettingsLink(.transfer, "Import and export", id: "data") {
                        NativeDataExport(session: dataExport, isExample: exampleNotice != nil) {
                            NativeSettingsImportButton()
                        }
                        .settingsSheetClose()
                    }
                } else {
                    SettingsRow(.transfer) { NativeSettingsImportButton() }
                }
                if let book = ledger.book {
                    SettingsLink(.trash, "Trash", id: "trash") {
                        NativeTrashList(spaceID: book.spaceID.rawValue, context: .settings).settingsSheetClose()
                    }
                }
                renameRow
            } header: {
                VStack(alignment: .leading) {
                    Text.shell("This space")
                        .accessibilityIdentifier("native.settings.scope.space")
                    if localBooks?.value == nil {
                        if exampleNotice != nil { Text.shell("Example book") } else { Text(verbatim: state.space.name) }
                    }
                }
                .foregroundStyle(Color.primary)
            }
        }

        @ViewBuilder private var renameRow: some View {
            if let localBooks {
                SettingsRow(.rename) { SettingsRenameSpaceRow(session: localBooks, naming: $naming) }
            }
        }

        private var personRows: some View {
            Section {
                if overviewContent != nil, ledger.book != nil {
                    SettingsRow(.layout) {
                        Button {
                            customizing = true
                        } label: {
                            SettingsActionLabel("Customize Overview")
                        }
                        .accessibilityIdentifier("native.settings.customizeOverview")
                    }
                }
                if let book = ledger.book {
                    SettingsLink(.account, "Default account", id: "account") {
                        LumenForm { NativeEntrySettings(page: .account(book.spaceID)) }
                            .navigationTitle(Text.shell("Default account"))
                            .toolbarTitleDisplayMode(.inline).settingsSheetClose()
                    }
                }
            } header: {
                Text.shell("Only you").foregroundStyle(Color.primary)
                    .accessibilityIdentifier("native.settings.scope.personHere")
            }
        }

        private var hasUnfinishedChanges: Bool {
            !ledger.pendingReviews.isEmpty || !ledger.foreignReviews.isEmpty || ledger.reviewStorageUnavailable
        }

        private var help: some View {
            Section {
                SettingsLink(.news, "What's new", id: "whatsNew") {
                    NativeWhatsNewList(version: NativeReleaseNotes.currentVersion ?? "").settingsSheetClose()
                }
                SettingsLink(.guides, "Setup guides", id: "guides") {
                    NativeSetupGuides().settingsSheetClose()
                }
                SettingsRow(.diagnostics) { NativeDiagnosticsLink() }
                SettingsPageLink(.about)
            } header: {
                Text.shell("Help").foregroundStyle(Color.primary)
            }
        }

        private var privacyQuickAction: some View {
            Section {
                SettingsRow {
                    SettingsEye(closed: amountsHidden)
                } content: {
                    Toggle(isOn: hidden) { Text.shell("Hide amounts") }
                        .accessibilityIdentifier("shell.settings.amounts")
                }
            } footer: {
                Text.shell("Hides amounts and the digits in names. The setting stays after the app restarts.")
                    .foregroundStyle(Lumen.secondaryInk)
            }
        }

        private var hidden: Binding<Bool> {
            Binding(
                get: { amountsHidden },
                set: { state.setAmountsHidden($0) },
            )
        }

    }
#endif
