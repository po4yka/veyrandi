public import SwiftUI

public enum DifferenceCardSurface: Hashable, Sendable {
    /// The lead sheet: a 48 pt hero and a Title 2 sentence. The screen owns the sheet, the title, and the period
    /// control.
    case lead
    /// A card in the page: a block header, a 34 pt hero, and a Title 3 sentence.
    case page
}

/// The Overview Difference card. It returns each request to its owner through `onIntent`, once.
public struct DifferenceCard: View {
    let summary: DifferenceSummary
    let surface: DifferenceCardSurface
    let onIntent: (DifferenceCardIntent) -> Void
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.nativeBookWritable) private var writable

    public init(
        summary: DifferenceSummary, surface: DifferenceCardSurface = .lead,
        onIntent: @escaping (DifferenceCardIntent) -> Void
    ) {
        self.summary = summary
        self.surface = surface
        self.onIntent = onIntent
    }

    public var body: some View {
        let content = DifferenceCardContent(summary: summary, locale: locale)
        VStack(alignment: .leading, spacing: 16) {
            if surface == .page {
                Button {
                    onIntent(.openDetail)
                } label: {
                    HStack {
                        Text("Cash flow", bundle: .module).font(VeyrandiTypography.font(.headline))
                        Spacer()
                        Image(systemName: "chevron.forward").foregroundStyle(.tertiary).accessibilityHidden(true)
                    }
                }
                .buttonStyle(.plain)
            }
            region(content)
            // A Viewer cannot add a record, so the empty card offers no Add.
            if let action = content.action, writable || action.intent != .addTransaction {
                Button {
                    onIntent(action.intent)
                } label: {
                    Label {
                        Text(verbatim: action.title)
                    } icon: {
                        content.image(action.glyph)
                    }
                    .font(VeyrandiTypography.font(.headline))
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
            }
        }
        .padding(surface == .page ? 16 : 0)
        .background {
            if surface == .page {
                RoundedRectangle(cornerRadius: 26, style: .continuous).fill(.background.secondary)
            }
        }
        // Hide replaces the values at once; show fades them in. Reduce Motion shows every change at once.
        .transaction(value: summary.isHidden) { transaction in
            transaction.animation = summary.isHidden || reduceMotion ? nil : Motion.fade
        }
        .transaction { transaction in
            if reduceMotion { transaction.animation = nil }
        }
    }

    private func region(_ content: DifferenceCardContent) -> some View {
        Button {
            onIntent(.openDetail)
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                DifferenceCardHero(content: content, large: surface == .lead, reduceMotion: reduceMotion)
                if content.state == .loading {
                    PlaceholderBar(fraction: 0.46, height: 15)
                } else {
                    content.captionText
                }
                DifferenceCardText(content: content, size: surface == .lead ? .lead : .card)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressedRegionStyle())
        .accessibilityIdentifier("summary.difference")
        // A Button is already one element. `.accessibilityElement(children: .ignore)` would wrap it in a second
        // element without the button trait.
        .accessibilityLabel(Text(verbatim: content.accessibilityLabel))
        .accessibilityActions {
            ForEach(content.menu, id: \.self) { item in
                Button {
                    onIntent(item.intent)
                } label: {
                    Text(verbatim: item.title)
                }
            }
        }
        .contextMenu {
            ForEach(content.menu, id: \.self) { item in
                Button {
                    onIntent(item.intent)
                } label: {
                    Label {
                        Text(verbatim: item.title)
                    } icon: {
                        content.image(item.glyph)
                    }
                }
            }
        }
    }
}

/// A quiet darkening of the whole region while pressed; no scale and no glow.
private struct PressedRegionStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .overlay { if configuration.isPressed { Color.primary.opacity(0.06) } }
    }
}
