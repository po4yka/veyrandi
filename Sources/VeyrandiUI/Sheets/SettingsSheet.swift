#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Native privacy preferences. Authentication changes require a fresh device-owner check.
    struct SettingsSheet: View {
        @Environment(ShellState.self) private var state
        @Environment(\.amountsHidden) private var amountsHidden
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeLocalBooksSession) private var localBooks
        @Environment(\.nativeDataExportSession) private var dataExport
        @State private var pendingReviews = false

        var body: some View {
            Form {
                privacyQuickAction
                catalogLinks
                Section {
                    if let book = ledger.book {
                        NavigationLink {
                            Form { NativeEntrySettings(page: .account(book.spaceID)) }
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
            }
            .accessibilityIdentifier("native.settings.form")
            .navigationTitle(Text.shell("Settings"))
            .sheet(isPresented: $pendingReviews) {
                NavigationStack { NativePendingReviews() }
            }
        }

        private var catalogLinks: some View {
            Section {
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
                    NativeTemplateList()
                } label: {
                    Text.shell("Templates")
                }
                .accessibilityIdentifier("native.settings.templates")
                NavigationLink {
                    NativeCommitmentsPage()
                } label: {
                    Text.shell("Commitments")
                }
                .accessibilityIdentifier("native.settings.commitments")
                if let book = ledger.book {
                    NavigationLink {
                        NativeTrashList(spaceID: book.spaceID.rawValue, context: .settings)
                    } label: {
                        Text.shell("Trash")
                    }
                    .accessibilityIdentifier("native.settings.trash")
                }
                Button {
                    pendingReviews = true
                } label: {
                    Text.shell("Unfinished changes")
                }
                .accessibilityIdentifier("native.settings.reviews")
                NativeSyncLink()
                NativeMembersLink()
            } header: {
                VStack(alignment: .leading) {
                    Text.shell("This space")
                        .accessibilityIdentifier("native.settings.scope.space")
                    Text(verbatim: state.space.name)
                }.foregroundStyle(Color.primary)
            }
        }

        private var personSettings: some View {
            Section {
                preferenceLink(.appearance)
                preferenceLink(.entryMode)
                preferenceLink(.currency)
                preferenceLink(.aiAnalysis)
                preferenceLink(.privacy)
                preferenceLink(.interface)
                preferenceLink(.notifications)
                NavigationLink {
                    NativeShortcutsHub()
                } label: {
                    Text.shell("Shortcuts and Siri")
                }
                .accessibilityIdentifier("native.settings.shortcuts")
                if let dataExport {
                    NavigationLink {
                        NativeDataExport(session: dataExport)
                    } label: {
                        Text.shell("Local data")
                    }
                    .accessibilityIdentifier("native.settings.data")
                }
                NativeSettingsImportButton()
                if let localBooks {
                    NavigationLink {
                        NativeLocalBooks(session: localBooks)
                    } label: {
                        Text.shell("On this device")
                    }
                    .accessibilityIdentifier("native.settings.localBooks")
                }
                NativeDataDeletionLink()
                NativeAccessLink()
                NavigationLink {
                    NativeWhatsNewList(version: NativeReleaseNotes.currentVersion ?? "")
                } label: {
                    Text.shell("What's new")
                }
                .accessibilityIdentifier("native.settings.whatsNew")
                preferenceLink(.about)
            } header: {
                Text.shell("You across all spaces").foregroundStyle(Color.primary)
                    .accessibilityIdentifier("native.settings.scope.personAll")
            }
        }

        private func preferenceLink(_ page: NativeSettingsPage.Kind) -> some View {
            NavigationLink {
                NativeSettingsPage(kind: page)
            } label: {
                Text.shell(page.title)
            }
            .accessibilityIdentifier("native.settings.\(page.rawValue)")
        }

        private var privacyQuickAction: some View {
            Section {
                Toggle(isOn: hidden) { Text.shell("Hide amounts") }
                    .accessibilityIdentifier("shell.settings.amounts")
            } footer: {
                Text.shell("Hides amounts across the app. The setting resets when the app restarts.")
                    .foregroundStyle(Color("ShellSecondaryLabel", bundle: .module))
            }
        }

        /// A setter that toggled would flip the state when SwiftUI sets the current value again.
        private var hidden: Binding<Bool> {
            Binding(
                get: { amountsHidden },
                set: { state.setAmountsHidden($0) },
            )
        }

    }
#endif
