import SwiftUI
import VeyrandiCore
import VeyrandiPresentation

extension DifferenceCardContent {
    var motionIdentity: String {
        switch hero {
        case .value(let money):
            let sign = money.amount.isNegative ? "minus" : money.amount.isZero ? "zero" : "plus"
            return "\(state)-\(money.currency.code)-\(sign)"
        case .time(let value):
            return "\(state)-time-\(value.hours.isNegative ? "minus" : value.hours.isZero ? "zero" : "plus")"
        case .hidden(let currency): return "\(state)-hidden-\(currency.code)"
        case .word(let word): return "\(state)-\(word)"
        case .placeholder: return "\(state)"
        }
    }

    func image(_ glyph: Glyph) -> Image {
        switch glyph {
        case .system(let name): Image(systemName: name)
        case .bundled(let name): Image(name, bundle: SummaryChip.glyphBundle)
        }
    }

    private func estimateWord(_ text: Localizer) -> Text {
        Text(verbatim: text("Estimate")).foregroundStyle(Color.primary)
    }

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
        return styled(caption)
    }

    @MainActor func leadCaption(day: String?) -> some View {
        let text = Localizer(locale: locale)
        let caption: Text =
            switch (day, status) {
            case (let day?, .estimate?):
                Text("Difference\u{00A0}· \(Text(verbatim: day))\u{00A0}· \(estimateWord(text))", bundle: .module)
            case (let day?, _): Text("Difference\u{00A0}· \(Text(verbatim: day))", bundle: .module)
            case (nil, .estimate?): Text("Difference\u{00A0}· \(estimateWord(text))", bundle: .module)
            case (nil, _): Text("Difference", bundle: .module)
            }
        return styled(caption)
    }

    @MainActor private func styled(_ caption: Text) -> some View {
        caption.font(VeyrandiTypography.font(.cardCaption)).foregroundStyle(
            Color("ShellSecondaryLabel", bundle: .presentation)
        )
        .fixedSize(horizontal: false, vertical: true)
    }
}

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
            case .time(let value):
                Text(verbatim: value.shown)
                    .font(VeyrandiTypography.font(large ? .heroLead : .hero)).monospacedDigit()
                    .foregroundStyle(Color.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            case .hidden(let currency):
                HeroFigure(.hidden(currency), size: large ? .lead : .card)
            case .word(let word):
                Text(verbatim: word).font(VeyrandiTypography.font(large ? .stateWordLead : .stateWord))
                    .foregroundStyle(Color.primary)
                    .fixedSize(horizontal: false, vertical: true)
            case .placeholder:
                RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.fill.tertiary)
                    .frame(maxWidth: 220, minHeight: large ? 48 : 34)
            }
        }
        .id(content.motionIdentity)
        .transition(.opacity)
        .frostOnShow(hidden: amountsHidden)
    }
}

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

struct DifferenceCardText: View {
    let content: DifferenceCardContent
    let size: SummarySentence.Size
    var showsFlowSeparately = false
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
            let sentences = content.sentences.dropFirst(showsFlowSeparately ? 1 : 0)
            let spans = SentenceSpans(text: Localizer(locale: content.locale), periodChip: size == .lead)
            SummarySentence(chip: content.chip, trailing: content.chipTrailing, size: size) { chip in
                sentences.dropFirst().reduce(
                    sentences.first?.text(spans, chip: chip) ?? Text(verbatim: "")
                ) {
                    Text("\($0) \($1.text(spans, chip: chip))")
                }
            }
            .frame(maxWidth: 720, alignment: .leading)
            .contentTransition(.numericText())
            .id([content.motionIdentity] + sentences.map(\.form))
            .transition(.opacity)
        }
    }
}

extension DifferenceSentence {
    var form: String {
        switch self {
        case .flow(let income, let expense): "flow-\(Self.side(income))-\(Self.side(expense))"
        case .largest: "largest"
        case .tie: "tie"
        case .tieCount: "tieCount"
        case .lifeFlow(let income, let expense): "lifeFlow-\(income != nil)-\(expense != nil)"
        case .lifeLargest: "lifeLargest"
        case .lifeTie: "lifeTie"
        case .lifeTieCount: "lifeTieCount"
        case .reflection: "reflection"
        case .lifeSide(_, let income): "lifeSide-\(income)"
        case .earned(let side): "earned-\(side.isEstimated)"
        case .spent(let side): "spent-\(side.isEstimated)"
        case .incomplete(let missing): "incomplete-\(missing.side)"
        case .empty: "empty"
        case .future: "future"
        case .error: "error"
        case .hidden: "hidden"
        }
    }

    private static func side(_ side: DifferenceTotals.Side?) -> String {
        guard let side else { return "none" }
        return side.isEstimated ? "estimate" : "exact"
    }
}

#if os(iOS)
    extension DifferenceCardContent {
        var lumenMood: LumenMood {
            guard state == .values || state == .estimate else { return .neutral }
            switch hero {
            case .value(let money): return money.amount.isNegative ? .deficit : .surplus
            case .time(let value): return value.hours.isNegative ? .deficit : .surplus
            case .hidden, .word, .placeholder: return .neutral
            }
        }
    }
#endif
