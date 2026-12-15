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
        @State private var pendingReviews = false
        @State private var customizing = false

        var body: some View {
            LumenForm {
                if let localBooks { SettingsSpacesSection(session: localBooks) }
                privacyQuickAction
                catalogLinks
                Section {
                    if overviewContent != nil, ledger.book != nil {
                        Button {
                            customizing = true
                        } label: {
                            Text.shell("Customize Overview")
                        }
                        .accessibilityIdentifier("native.settings.customizeOverview")
                    }
                    if let book = ledger.book {
                        NavigationLink {
                            LumenForm { NativeEntrySettings(page: .account(book.spaceID)) }
                                .navigationTitle(Text.shell("Default account"))
                                .toolbarTitleDisplayMode(.inline).settingsSheetClose()
                        } label: {
                            Text.shell("Default account")
                        }
                        .accessibilityIdentifier("native.settings.account")
                    }
                } header: {
                    Text.shell("You in this space").foregroundStyle(Color.primary)
                        .accessibilityIdentifier("native.settings.scope.personHere")
                }
                personSettings
                help
            }
            .accessibilityIdentifier("native.settings.form")
            .navigationTitle(Text.shell("Settings"))
            .sheet(isPresented: $pendingReviews) {
                NavigationStack { NativePendingReviews() }
            }
            .sheet(isPresented: $customizing) { NativeOverviewCustomization() }
        }

        private var catalogLinks: some View {
            Section {
                NativeMembersLink()
                NavigationLink {
                    NativeCatalogList()
                } label: {
                    Text.shell("Categories and tags")
                }
                .accessibilityIdentifier("native.settings.catalog")
                NavigationLink {
                    NativePayeeRuleList()
                } label: {
                    Text.shell("Payees and rules")
                }
                .accessibilityIdentifier("native.settings.payees")
                NavigationLink {
                    NativeCommitmentsPage()
                } label: {
                    Text.shell("Commitments")
                }
                .accessibilityIdentifier("native.settings.commitments")
                spaceRows
            } header: {
                VStack(alignment: .leading) {
                    Text.shell("This space")
                        .accessibilityIdentifier("native.settings.scope.space")
                    if exampleNotice != nil { Text.shell("Example book") } else { Text(verbatim: state.space.name) }
                }.foregroundStyle(Color.primary)
            }
        }

        @ViewBuilder private var spaceRows: some View {
            NavigationLink {
                NativeTemplateList()
            } label: {
                Text.shell("Templates")
            }
            .accessibilityIdentifier("native.settings.templates")
            if let book = ledger.book {
                NavigationLink {
                    NativeTrashList(spaceID: book.spaceID.rawValue, context: .settings)
                } label: {
                    Text.shell("Trash")
                }
                .accessibilityIdentifier("native.settings.trash")
            }
            if let dataExport {
                NavigationLink {
                    NativeDataExport(session: dataExport, isExample: exampleNotice != nil) {
                        NativeSettingsImportButton()
                    }
                } label: {
                    Text.shell("Import and export")
                }
                .accessibilityIdentifier("native.settings.data")
            } else {
                NativeSettingsImportButton()
            }
            Button {
                pendingReviews = true
            } label: {
                Text.shell("Unfinished changes")
            }
            .accessibilityIdentifier("native.settings.reviews")
            if let localBooks { SettingsRenameSpaceRow(session: localBooks) }
            NativeDataDeletionLink()
        }

        private var personSettings: some View {
            Section {
                NativeSyncLink()
                preferenceLink(.appearance)
                preferenceLink(.entryMode)
                preferenceLink(.currency)
                preferenceLink(.privacy)
                NativeAccessLink()
                preferenceLink(.interface)
                preferenceLink(.notifications)
                NavigationLink {
                    NativeConnectionsPage()
                } label: {
                    Text.shell("Connections")
                }
                .accessibilityIdentifier("native.settings.connections")
                preferenceLink(.aiAnalysis)
                if let localBooks {
                    NavigationLink {
                        NativeLocalBooks(session: localBooks)
                    } label: {
                        Text.shell("On this device")
                    }
                    .accessibilityIdentifier("native.settings.localBooks")
                }
            } header: {
                Text.shell("You across all spaces").foregroundStyle(Color.primary)
                    .accessibilityIdentifier("native.settings.scope.personAll")
            }
        }

        private var help: some View {
            Section {
                NavigationLink {
                    NativeWhatsNewList(version: NativeReleaseNotes.currentVersion ?? "")
                } label: {
                    Text.shell("What's new")
                }
                .accessibilityIdentifier("native.settings.whatsNew")
                NavigationLink {
                    NativeSetupGuides()
                } label: {
                    Text.shell("Setup guides")
                }
                .accessibilityIdentifier("native.settings.guides")
                NativeDiagnosticsLink()
                preferenceLink(.about)
            } header: {
                Text.shell("Help").foregroundStyle(Color.primary)
            }
        }

        private func preferenceLink(_ page: NativeSettingsPage.Kind) -> some View {
            NavigationLink {
                NativeSettingsPage(kind: page)
            } label: {
                if page == .aiAnalysis {
                    Label {
                        Text.shell(page.title)
                    } icon: {
                        ThinkingOrbMark()
                    }
                } else {
                    Text.shell(page.title)
                }
            }
            .accessibilityIdentifier("native.settings.\(page.rawValue)")
        }

        private var privacyQuickAction: some View {
            Section {
                Toggle(isOn: hidden) { Text.shell("Hide amounts") }
                    .accessibilityIdentifier("shell.settings.amounts")
            } footer: {
                Text.shell("Hides amounts across the app. The setting resets when the app restarts.")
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
