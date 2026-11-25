public import SwiftUI

public enum DifferenceCardSurface: Hashable, Sendable {
    case lead
    case page
}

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

private struct PressedRegionStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .overlay { if configuration.isPressed { Color.primary.opacity(0.06) } }
    }
}
