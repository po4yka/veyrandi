#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    /// Native privacy preferences. Authentication changes require a fresh device-owner check.
    struct SettingsSheet: View {
        @Environment(ShellState.self) private var state
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var amountsHidden
        @Environment(\.applicationLockSession) private var lockSession
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(\.nativeLocalBooksSession) private var localBooks
        @Environment(\.nativeDataExportSession) private var dataExport
        @State private var rateEditor: NativeManualRateEditorSelection?
        @State private var pendingReviews = false

        var body: some View {
            ScrollViewReader { proxy in
                Form {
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
                    } header: {
                        Text(verbatim: state.space.name)
                    }
                    privacySettings
                    NativeAppearanceSettings()
                    NativeEntrySettings()
                    NativeInterfaceSettings()
                    NativeCurrencySettings(onEdit: { rateEditor = $0 })
                    NativeNotificationSettings()
                    dataSettings
                    Section { NativeDataDeletionLink() }
                    Section {
                        Button {
                            pendingReviews = true
                        } label: {
                            Text.shell("Unfinished changes")
                        }
                        .accessibilityIdentifier("native.settings.reviews")
                    }
                }
                .accessibilityIdentifier("native.settings.form")
                .onChange(of: locale.identifier) {
                    proxy.scrollTo("native.settings.language", anchor: .center)
                }
            }
            .navigationTitle(Text.shell("Settings"))
            .sheet(item: $rateEditor) { selection in
                if let currencySession {
                    NativeCurrencyRateEditor(session: currencySession, selection: selection, inputLocale: locale)
                }
            }
            .sheet(isPresented: $pendingReviews) {
                NavigationStack { NativePendingReviews() }
            }
        }

        @ViewBuilder
        private var dataSettings: some View {
            if let dataExport {
                Section {
                    NavigationLink {
                        NativeDataExport(session: dataExport)
                    } label: {
                        Text.shell("Local data")
                    }
                    .accessibilityIdentifier("native.settings.data")
                } header: {
                    Text.shell("Data")
                        .accessibilityIdentifier("native.settings.data.header")
                }
            }
            if let localBooks {
                Section {
                    NavigationLink {
                        NativeLocalBooks(session: localBooks)
                    } label: {
                        Text.shell("On this device")
                    }
                    .accessibilityIdentifier("native.settings.localBooks")
                } header: {
                    Text.shell("Data")
                }
            }
        }

        private var privacySettings: some View {
            Section {
                Toggle(isOn: hidden) {
                    Text.shell("Hide amounts")
                }
                .accessibilityIdentifier("shell.settings.amounts")
                if let lockSession {
                    Toggle(isOn: authentication(lockSession)) { Text.shell("Require authentication") }
                        .disabled(lockSession.isAuthenticating)
                        .accessibilityIdentifier("native.settings.lock")
                    if lockSession.preference == .immediate {
                        Button {
                            lockSession.lockNow()
                        } label: {
                            Text.shell("Lock now")
                        }
                        .buttonStyle(.actionCapsule)
                        .accessibilityIdentifier("native.settings.lockNow")
                    }
                    Text.shell(
                        "Locks when you leave the app. System authentication restores your page and draft.",
                    )
                    .font(.footnote).foregroundStyle(Color("ShellSecondaryLabel", bundle: .module))
                    NativeAuthenticationStatus(status: lockSession.status)
                        .accessibilityIdentifier("native.settings.authenticationStatus")
                }
            } header: {
                Text.shell("Privacy")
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

        private func authentication(_ session: AppLockSession) -> Binding<Bool> {
            Binding(
                get: { session.preference == .immediate },
                set: { enabled in
                    Task {
                        _ = await session.setPreference(
                            enabled ? .immediate : .disabled,
                            reason: Localizer(locale: locale)("Unlock Veyrandi"),
                        )
                    }
                },
            )
        }
    }
#endif
