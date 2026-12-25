#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    enum SettingsIcon: String {
        case categories = "tag"
        case account = "wallet"
        case transfer = "arrow-left-right"
        case members = "settings-members"
        case payees = "settings-payees"
        case rules = "settings-rules"
        case templates = "settings-templates"
        case trash = "settings-trash"
        case unfinished = "settings-unfinished"
        case rename = "settings-rename"
        case layout = "settings-layout"
        case cloud = "settings-cloud"
        case spaces = "settings-spaces"
        case connections = "settings-connections"
        case analysis = "settings-analysis"
        case shield = "settings-shield"
        case access = "settings-access"
        case appearance = "settings-appearance"
        case keypad = "settings-keypad"
        case currency = "settings-currency"
        case language = "settings-language"
        case bell = "settings-bell"
        case news = "gift"
        case guides = "settings-guides"
        case shortcuts = "settings-shortcuts"
        case pay = "settings-pay"
        case messages = "settings-messages"
        case diagnostics = "settings-diagnostics"
        case about = "settings-about"
        case delete = "settings-delete"
    }

    struct SettingsGlyph: View {
        let icon: SettingsIcon
        @Environment(\.colorSchemeContrast) private var contrast
        @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1

        private static let box: CGFloat = 0.864
        private var side: CGFloat { 22 * min(scale, 1.4) }

        var body: some View {
            Image(icon.rawValue, bundle: .presentation)
                .font(.system(size: side / Self.box))
                .imageScale(.small)
                .symbolRenderingMode(contrast == .standard ? .hierarchical : .monochrome)
                .opacity(contrast == .standard ? 0.88 : 1)
        }
    }
#endif
