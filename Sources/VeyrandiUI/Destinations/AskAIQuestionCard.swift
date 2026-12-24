import Foundation
import VeyrandiCore

extension NativeAskAISuggestionText {
    static func localizer(_ language: AppLanguage, interface: Locale) -> Localizer {
        Localizer(locale: AppLanguage(matching: interface) == language ? interface : language.locale)
    }
}

#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct AskAIQuestionCard: View {
        let index: Int
        let suggestion: NativeAskAISuggestion
        let say: Localizer
        let enabled: Bool
        let awake: Bool
        let moves: Bool
        let asked: Bool
        let choose: () -> Void
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @ScaledMetric(relativeTo: .title3) private var scale: CGFloat = 1

        var body: some View {
            Button(action: choose) {
                HStack(alignment: .lastTextBaseline, spacing: 12) {
                    Text(text)
                        .font(asked ? Font.allo(.body) : VeyrandiTypography.font(.summaryCard))
                        .tracking(
                            asked ? 0 : VeyrandiTypography.tracking(.summaryCard, scale: scale, locale: say.locale)
                        )
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .contentTransition(asked ? .identity : .opacity)
                    if !asked {
                        Spacer(minLength: 0)
                        Image(systemName: "arrow.up").font(Font.allo(.footnote, weight: .medium))
                            .foregroundStyle(.tint).opacity(awake ? 1 : 0)
                            .accessibilityHidden(true)
                    }
                }
                .padding(.horizontal, asked ? 12 : 20).padding(.vertical, asked ? 8 : 16)
                .background {
                    RoundedRectangle(
                        cornerRadius: asked ? NativeConversationQuestionBubble.radius : Lumen.cardRadius,
                        style: .continuous
                    )
                    .fill(asked ? Color(.tertiarySystemFill) : Lumen.card)
                }
                .overlay { LumenVeilEdge().opacity(asked ? 0 : 1) }
                .contentShape(.rect(cornerRadius: asked ? NativeConversationQuestionBubble.radius : Lumen.cardRadius))
            }
            .buttonStyle(.lumenPress)
            .disabled(!enabled && !asked)
            .allowsHitTesting(!asked)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .animation(
                moves ? Motion.fade.delay(Motion.seconds(Motion.stagger * 5) * Double(index)) : nil,
                value: AskAIWake(awake: awake, language: say.locale.identifier)
            )
            .accessibilityLabel(Text(spoken))
            .accessibilityRemoveTraits(asked ? .isButton : [])
            .accessibilityIdentifier(
                asked ? "native.analysis.asked" : "native.analysis.suggestion.\(index)")
        }

        private var text: AttributedString {
            if asked {
                return hidden
                    ? AttributedString(Localizer(locale: locale)("Question hidden"))
                    : tagged(NativeAskAISuggestionText.sent(suggestion, say: say))
            }
            var text = tagged(NativeAskAISuggestionText.question(suggestion, hidden: hidden, say: say))
            let parts = NativeAskAISuggestionText.emphasis(suggestion, hidden: hidden, say: say)
            text.foregroundColor = awake && parts.isEmpty ? Color.primary : Lumen.secondaryInk
            for part in parts where awake {
                if let range = text.range(of: part) { text[range].foregroundColor = Color.primary }
            }
            return text
        }

        private var spoken: AttributedString {
            asked
                ? text
                : tagged(NativeAskAISuggestionText.question(suggestion, hidden: hidden, say: say, spoken: true))
        }

        private func tagged(_ words: String) -> AttributedString {
            var text = AttributedString(words)
            text.languageIdentifier = say.locale.identifier(.bcp47)
            return text
        }
    }

    private struct AskAIWake: Equatable {
        let awake: Bool
        let language: String
    }
#endif
