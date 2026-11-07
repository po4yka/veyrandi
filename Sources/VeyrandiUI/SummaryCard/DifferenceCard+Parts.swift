import SwiftUI
import VeyrandiCore

extension DifferenceCardContent {
    /// A change of this identity crossfades the figure and the text; a value change keeps it and rolls digits.
    var motionIdentity: String {
        switch hero {
        case .value(let money):
            let sign = money.amount.isNegative ? "minus" : money.amount.isZero ? "zero" : "plus"
            return "\(state)-\(money.currency.code)-\(sign)"
        case .hidden(let currency): return "\(state)-hidden-\(currency.code)"
        case .word(let word): return "\(state)-\(word)"
        case .placeholder: return "\(state)"
        }
    }

    func image(_ glyph: Glyph) -> Image {
        switch glyph {
        case .system(let name): Image(systemName: name)
        // Not decorative: a context menu hides the whole item from VoiceOver when its image is decorative.
        case .bundled(let name): Image(name, bundle: SummaryChip.glyphBundle)
        }
    }

    private func estimateWord(_ text: Localizer) -> Text {
        Text(verbatim: text("Estimate")).foregroundStyle(Color.primary)
    }

    /// Preserve the canonical secondary caption role; meaning-changing Estimate stays primary.
    @MainActor var captionText: some View {
        let text = Localizer(locale: locale)
        let period = Text(verbatim: period)
        let caption: Text =
            switch status {
            case .inProgress?:
                Text("Difference\u{00A0}· \(period)\u{00A0}· \(Text(verbatim: text("in progress")))", bundle: .module)
            case .estimate?:
                Text("Difference\u{00A0}· \(period)\u{00A0}· \(estimateWord(text))", bundle: .module)
            case nil:
                Text("Difference\u{00A0}· \(period)", bundle: .module)
            }
        return caption.font(VeyrandiTypography.font(.cardCaption)).foregroundStyle(
            Color("ShellSecondaryLabel", bundle: .module)
        )
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// The hero: the figure, the hidden figure, a state word, or a static placeholder.
struct DifferenceCardHero: View {
    let content: DifferenceCardContent
    let large: Bool
    let reduceMotion: Bool
    @Environment(\.amountsHidden) private var amountsHidden

    var body: some View {
        Group {
            switch content.hero {
            case .value(let money):
                HeroFigure(.amount(money), size: large ? .lead : .card)
                    .contentTransition(
                        reduceMotion
                            ? .identity
                            : .numericText(value: (money.amount.decimalValue as NSDecimalNumber).doubleValue))
            case .hidden(let currency):
                HeroFigure(.hidden(currency), size: large ? .lead : .card)
            case .word(let word):
                Text(verbatim: word).font(VeyrandiTypography.font(large ? .stateWordLead : .stateWord))
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            case .placeholder:
                RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.fill.tertiary)
                    .frame(maxWidth: 220, minHeight: large ? 48 : 34)
            }
        }
        // A new sign, currency, or state crossfades the whole figure; a value change rolls digits.
        .id(content.motionIdentity)
        .transition(.opacity)
        .frostOnShow(hidden: amountsHidden)
    }
}

/// A static placeholder in the sheet fill: no shimmer and no gradient (DESIGN.md §4).
struct PlaceholderBar: View {
    let fraction: Double
    let height: CGFloat

    var body: some View {
        Color.clear.frame(height: height)
            .overlay(alignment: .leading) {
                GeometryReader { proxy in
                    RoundedRectangle(cornerRadius: 8, style: .continuous).fill(.fill.tertiary)
                        .frame(width: proxy.size.width * fraction)
                }
            }
    }
}

/// The summary text: one or two localized sentences with at most one chip, or static placeholders while loading.
struct DifferenceCardText: View {
    let content: DifferenceCardContent
    let size: SummarySentence.Size
    @Environment(\.amountsHidden) private var amountsHidden

    var body: some View {
        text.frostOnShow(hidden: amountsHidden)
    }

    @ViewBuilder private var text: some View {
        if content.state == .loading {
            VStack(alignment: .leading, spacing: 9) {
                ForEach([1.0, 0.88, 0.64], id: \.self) { PlaceholderBar(fraction: $0, height: 20) }
            }
        } else {
            let spans = SentenceSpans(text: Localizer(locale: content.locale))
            SummarySentence(chip: content.chip, trailing: content.chipTrailing, size: size) { chip in
                content.sentences.dropFirst().reduce(
                    content.sentences.first?.text(spans, chip: chip) ?? Text(verbatim: "")
                ) {
                    Text("\($0) \($1.text(spans, chip: chip))")
                }
            }
            // A lead sentence stops at the readable width of a regular window.
            .frame(maxWidth: 720, alignment: .leading)
            // The same forms with new values keep their words in place; a new form, chip, sign, currency, or state
            // crossfades the whole text.
            .contentTransition(.numericText())
            .id([content.motionIdentity] + content.sentences.map(\.form))
            .id(content.chip)
            .transition(.opacity)
        }
    }
}

extension DifferenceSentence {
    /// The form without its values, so that a value change keeps the identity of the text.
    var form: String {
        switch self {
        case .flow(let income, let expense):
            "flow-\(String(describing: income?.isEstimated))-\(String(describing: expense?.isEstimated))"
        case .largest(let chip, _): "largest-\(chip.name)"
        case .tie: "tie"
        case .tieCount: "tieCount"
        case .earned(let side): "earned-\(side.isEstimated)"
        case .spent(let side): "spent-\(side.isEstimated)"
        case .incomplete(let missing): "incomplete-\(missing.side)"
        case .empty: "empty"
        case .future: "future"
        case .error: "error"
        case .hidden: "hidden"
        }
    }
}
