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
        case shield = "settings-shield"
        case access = "settings-access"
        case appearance = "settings-appearance"
        case keypad = "settings-keypad"
        case currency = "settings-currency"
        case language = "settings-language"
        case bell = "settings-bell"
        case news = "settings-news"
        case guides = "settings-guides"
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
                .opacity(0.88)
        }
    }

    struct SettingsEye: View {
        let closed: Bool
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1

        var body: some View {
            let side = 22 * min(scale, 1.4)
            SettingsEyeShape(lid: closed ? 1 : 0)
                .stroke(style: StrokeStyle(lineWidth: side * 2.2 / 24, lineCap: .round, lineJoin: .round))
                .frame(width: side, height: side)
                .opacity(0.88)
                .animation(reduceMotion ? nil : Motion.settle(Motion.short), value: closed)
        }
    }

    private struct SettingsEyeShape: Shape {
        var lid: Double

        var animatableData: Double {
            get { lid }
            set { lid = newValue }
        }

        func path(in rect: CGRect) -> Path {
            let unit = rect.width / 24
            let left = CGPoint(x: 2.4, y: 11.4), right = CGPoint(x: 21.6, y: 11.4)
            return Path { path in
                path.move(to: left)
                path.addQuadCurve(to: right, control: CGPoint(x: 12, y: 21.4))
                path.move(to: left)
                path.addQuadCurve(to: right, control: CGPoint(x: 12, y: 1.4 + 20 * lid))
                let pupil = 3 * (1 - lid)
                if pupil > 0.1 {
                    path.addEllipse(
                        in: CGRect(x: 9, y: 11.4 + 5 * lid - pupil, width: 6, height: 2 * pupil))
                }
                for (start, reach) in Self.lashes where lid > 0 {
                    path.move(to: start)
                    path.addLine(to: CGPoint(x: start.x + reach.dx * lid, y: start.y + reach.dy * lid))
                }
            }
            .applying(CGAffineTransform(translationX: rect.minX, y: rect.minY).scaledBy(x: unit, y: unit))
        }

        private static let lashes: [(CGPoint, CGVector)] = [
            (CGPoint(x: 5.8, y: 14.2), CGVector(dx: -2, dy: 2.8)),
            (CGPoint(x: 12, y: 16.4), CGVector(dx: 0, dy: 3.6)),
            (CGPoint(x: 18.2, y: 14.2), CGVector(dx: 2, dy: 2.8)),
        ]
    }

    struct SettingsRow<Icon: View, Content: View>: View {
        let icon: Icon
        let content: Content
        @Environment(\.dynamicTypeSize) private var textSize

        init(@ViewBuilder icon: () -> Icon, @ViewBuilder content: () -> Content) {
            self.icon = icon()
            self.content = content()
        }

        var body: some View {
            Group(subviews: content) { rows in
                ForEach(rows) { row in
                    HStack(spacing: 12) {
                        if !textSize.isAccessibilitySize {
                            icon.frame(width: 26).accessibilityHidden(true)
                        }
                        row
                    }
                }
            }
        }
    }

    extension SettingsRow where Icon == SettingsGlyph {
        init(_ icon: SettingsIcon, @ViewBuilder content: () -> Content) {
            self.init(icon: { SettingsGlyph(icon: icon) }, content: content)
        }
    }

    struct SettingsBackupStyle: LabeledContentStyle {
        let backup: Text?

        func makeBody(configuration: Configuration) -> some View {
            LabeledContent {
                configuration.content.foregroundStyle(Lumen.secondaryInk)
            } label: {
                configuration.label
                if let backup { backup.font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk) }
            }
            .labeledContentStyle(.automatic)
        }
    }
#endif
