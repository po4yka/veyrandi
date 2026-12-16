#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    enum NativeSetupGuide: String, CaseIterable, Identifiable {
        case widgets, shortcuts, wallet, messages, sharing

        var id: String { rawValue }

        static func available(sync: Bool, sharing: Bool) -> [Self] {
            allCases.filter { $0 != .sharing || (sync && sharing) }
        }

        var title: LocalizedStringKey {
            switch self {
            case .widgets: "Home Screen widgets"
            case .shortcuts: "Shortcuts and Siri"
            case .wallet: "Apple Pay capture"
            case .messages: "Bank messages"
            case .sharing: "Shared spaces"
            }
        }

        var symbol: String {
            switch self {
            case .widgets: "square.grid.2x2"
            case .shortcuts: "square.2.layers.3d"
            case .wallet: "wallet.pass"
            case .messages: "message"
            case .sharing: "person.2"
            }
        }

        var steps: [LocalizedStringKey] {
            switch self {
            case .widgets:
                [
                    "Touch and hold the Home Screen until the apps jiggle.",
                    "Tap Edit, then Add Widget, and choose Veyrandi.",
                    "Choose a widget and a size, then tap Add Widget.",
                    "Hide amounts and the app lock also hide the amounts in widgets.",
                ]
            case .shortcuts:
                [
                    "Open the Shortcuts app and tap the plus button.",
                    "Search for Veyrandi. Its actions show in a list.",
                    "Add an action, such as Record expense, and fill in its values.",
                    "You review and save each record in Veyrandi.",
                ]
            case .wallet:
                [
                    "In the Shortcuts app, open Automation and tap the plus button.",
                    "Choose Transaction, select your cards, and choose Run Immediately.",
                    "Add the Veyrandi action Record a Wallet payment. Pass it the amount and the merchant.",
                    "Each payment waits in Veyrandi as a draft until you review it.",
                ]
            case .messages:
                [
                    "In the Shortcuts app, open Automation and tap the plus button.",
                    "Choose Message, set the sender to your bank, and choose Run Immediately.",
                    "Add the Veyrandi action Capture a bank message. Pass it the message text.",
                    "Each message waits in Veyrandi as a draft until you review it.",
                ]
            case .sharing:
                [
                    "Turn on iCloud sync in Sync and backup.",
                    "Open Members and sharing in the settings of the space.",
                    "Tap Invite someone, enter an email or phone, choose a role, and share the link.",
                    "The other person opens the link and taps Join.",
                ]
            }
        }
    }

    struct NativeSetupGuides: View {
        @Environment(\.nativeSyncSession) private var sync
        @Environment(\.nativeSharingSession) private var sharing

        static func page(_ guide: NativeSetupGuide) -> some View { NativeSetupGuidePage(guide: guide) }

        private var guides: [NativeSetupGuide] {
            NativeSetupGuide.available(sync: sync != nil, sharing: sharing != nil)
        }

        var body: some View {
            LumenForm {
                ForEach(guides) { guide in
                    NavigationLink {
                        NativeSetupGuidePage(guide: guide)
                    } label: {
                        Label {
                            Text.shell(guide.title)
                        } icon: {
                            Image(systemName: guide.symbol)
                        }
                    }
                    .accessibilityIdentifier("native.settings.guide.\(guide.rawValue)")
                }
            }
            .navigationTitle(Text.shell("Setup guides")).toolbarTitleDisplayMode(.inline)
            .settingsSheetClose()
        }
    }

    private struct NativeSetupGuidePage: View {
        let guide: NativeSetupGuide

        var body: some View {
            LumenForm {
                Section {
                    ForEach(Array(guide.steps.enumerated()), id: \.offset) { index, step in
                        Label {
                            Text.shell(step)
                        } icon: {
                            Text(verbatim: "\(index + 1)").monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                        }
                    }
                }
            }
            .navigationTitle(Text.shell(guide.title)).toolbarTitleDisplayMode(.inline)
            .accessibilityIdentifier("native.settings.guide.page")
        }
    }
#endif
