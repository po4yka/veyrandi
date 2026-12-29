#if os(iOS)
    import SwiftUI

    struct NativeSettingsPage: View {
        enum Kind: String {
            case appearance, entryMode, currency, aiAnalysis, privacy, interface, notifications, about
            var title: String.LocalizationValue {
                switch self {
                case .appearance: "Appearance"
                case .entryMode: "Entry mode"
                case .currency: "Currency and rates"
                case .aiAnalysis: "AI analysis"
                case .privacy: "Privacy"
                case .interface: "Language and region"
                case .notifications: "Notifications"
                case .about: "About Veyrandi"
                }
            }
            var icon: SettingsIcon {
                switch self {
                case .appearance: .appearance
                case .entryMode: .keypad
                case .currency: .currency
                case .aiAnalysis: .analysis
                case .privacy: .shield
                case .interface: .language
                case .notifications: .bell
                case .about: .about
                }
            }
        }
        let kind: Kind
        @Environment(\.locale) private var locale
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.nativeSystemSurfaceSession) private var surfaces
        @State private var rateEditor: NativeManualRateEditorSelection?

        var body: some View {
            ScrollViewReader { proxy in
                LumenForm {
                    switch kind {
                    case .appearance: NativeAppearanceSettings()
                    case .entryMode:
                        NativeEntryPreferenceSections()
                    case .currency: NativeCurrencySettings(onEdit: { rateEditor = $0 })
                    case .aiAnalysis: NativeAISettings()
                    case .privacy:
                        NativePrivacySettings()
                        if let surfaces { NativeSearchNamesSettings(session: surfaces) }
                    case .interface: NativeInterfaceSettings()
                    case .about: NativeAboutSettings()
                    case .notifications:
                        NativeNotificationSettings()
                        if let surfaces { NativeUpcomingReminderSettings(session: surfaces) }
                    }
                }
                .accessibilityIdentifier("native.settings.page.\(kind.rawValue)")
                .onChange(of: locale.identifier) {
                    if kind == .interface { proxy.scrollTo("native.settings.language", anchor: .center) }
                }
            }
            .lumenSheetTitle(kind.title)
            .settingsSheetClose()
            .sheet(item: $rateEditor) { selection in
                if let currency {
                    NativeCurrencyRateEditor(session: currency, selection: selection, inputLocale: locale)
                }
            }
        }
    }
#endif
