#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct SettingsEverywhereSections: View {
        let loaded: Bool
        @Environment(\.nativeLocalBooksSession) private var localBooks
        @Environment(\.nativeSyncSession) private var sync
        @Environment(\.nativeAutomaticBackupSession) private var backup
        @Environment(\.nativeAISettingsSession) private var assistant
        @Environment(\.nativeAppearanceMode) private var appearance
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.nativeInterfaceSession) private var interface

        var body: some View {
            Section {
                SettingsRow(.cloud) { syncLink }
                if let localBooks {
                    SettingsLink(.spaces, "Spaces on this device", id: "localBooks") {
                        NativeLocalBooks(session: localBooks).settingsSheetClose()
                    }
                }
                SettingsLink(.connections, "Connections", id: "connections") {
                    NativeConnectionsPage().settingsSheetClose()
                }
                SettingsPageLink(.aiAnalysis, value: route)
                SettingsPageLink(.privacy)
                SettingsRow(.access) { NativeAccessLink() }
            } header: {
                Text.shell("All spaces").foregroundStyle(Color.primary)
                    .accessibilityIdentifier("native.settings.scope.personAll")
            }
            Section {
                SettingsPageLink(.appearance, value: mode)
                SettingsPageLink(.entryMode)
                SettingsPageLink(
                    .currency, value: currency?.value?.reportingCurrency.map { Text(verbatim: $0.code) })
                SettingsPageLink(.interface, value: language)
                SettingsPageLink(.notifications)
            } header: {
                Text.shell("App").foregroundStyle(Color.primary)
                    .accessibilityIdentifier("native.settings.scope.app")
            }
        }

        @ViewBuilder private var syncLink: some View {
            let last = backup?.backups.first?.createdAt
            if sync == nil {
                NativeSyncLink().badge(last.map { Text($0, format: .relative(presentation: .named)) })
            } else {
                NativeSyncLink().labeledContentStyle(SettingsBackupStyle(backup: loaded ? copy(last) : nil))
            }
        }

        private func copy(_ last: Date?) -> Text? {
            guard let backup, last != nil || !backup.failed else { return nil }
            return last.map { Text.shell("Backup of \($0, format: .dateTime.day().month())") }
                ?? Text.shell("No backup yet")
        }

        private var route: Text? {
            guard loaded, let assistant, !assistant.storeUnavailable else { return nil }
            return switch assistant.preferences.route {
            case .off: Text.shell("Off")
            case .onDevice: Text.shell("On this device")
            case .cloud(let provider): Text(verbatim: provider.name)
            }
        }

        private var mode: Text {
            switch appearance {
            case .system: Text.shell("System setting")
            case .light: Text.shell("Light")
            case .dark: Text.shell("Dark")
            }
        }

        private var language: Text? {
            interface?.value.map { value in
                value.language.map { Text(verbatim: $0.nativeName) } ?? Text.shell("System setting")
            }
        }
    }

    struct SettingsLink<Page: View>: View {
        let icon: SettingsIcon
        let title: LocalizedStringKey
        let id: String
        @ViewBuilder let page: Page

        init(_ icon: SettingsIcon, _ title: LocalizedStringKey, id: String, @ViewBuilder page: () -> Page) {
            self.icon = icon
            self.title = title
            self.id = id
            self.page = page()
        }

        var body: some View {
            SettingsRow(icon) {
                NavigationLink {
                    page
                } label: {
                    Text.shell(title)
                }
                .accessibilityIdentifier("native.settings.\(id)")
            }
        }
    }

    struct SettingsPageLink: View {
        let kind: NativeSettingsPage.Kind
        let value: Text?

        init(_ kind: NativeSettingsPage.Kind, value: Text? = nil) {
            self.kind = kind
            self.value = value
        }

        var body: some View {
            SettingsRow {
                if let icon = kind.icon { SettingsGlyph(icon: icon) } else { ThinkingOrbMark() }
            } content: {
                NavigationLink {
                    NativeSettingsPage(kind: kind)
                } label: {
                    if let value {
                        LabeledContent {
                            value
                        } label: {
                            Text.shell(kind.title)
                        }
                    } else {
                        Text.shell(kind.title)
                    }
                }
                .accessibilityIdentifier("native.settings.\(kind.rawValue)")
            }
        }
    }
#endif
