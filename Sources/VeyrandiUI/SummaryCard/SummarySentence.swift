public import SwiftUI

/// A summary sentence with at most one inline chip (DESIGN.md §4).
///
/// The caller builds the localized sentence from the chip `Text`. The view calls `sentence` once for the capsule
/// form and once for the plain form and shows the capsule form only when the chip and `trailing` fit on one line.
public struct SummarySentence: View {
    public enum Size: Hashable, Sendable {
        /// Title 2 on a lead sheet.
        case lead
        /// Title 3 on a card in the page.
        case card
    }

    let chip: SummaryChip?
    let trailing: String
    let size: Size
    let sentence: (Text) -> Text
    @Environment(\.colorScheme) private var colorScheme
    @ScaledMetric(relativeTo: .title2) private var padding = 1.4
    @ScaledMetric(relativeTo: .title2) private var leadScale: CGFloat = 1
    @ScaledMetric(relativeTo: .title3) private var cardScale: CGFloat = 1

    public init(chip: SummaryChip?, trailing: String = "", size: Size = .lead, sentence: @escaping (Text) -> Text) {
        self.chip = chip
        self.trailing = trailing
        self.size = size
        self.sentence = sentence
    }

    public var body: some View {
        if let chip {
            ViewThatFits(in: .horizontal) {
                ChipFitLayout {
                    paragraph(capsule(chip)).textRenderer(ChipRenderer(colorScheme: colorScheme))
                    Text("\(capsule(chip))\(trailing)").tracking(tracking).font(font).fixedSize().hidden()
                }
                paragraph(plain(chip))
            }
        } else {
            paragraph(Text(verbatim: ""))
        }
    }

    private var font: Font { VeyrandiTypography.font(size == .lead ? .summary : .summaryCard) }
    private var chipFont: Font { VeyrandiTypography.font(size == .lead ? .summaryChip : .summaryCardChip) }
    private var tracking: CGFloat {
        size == .lead
            ? VeyrandiTypography.tracking(.summary, scale: leadScale)
            : VeyrandiTypography.tracking(.summaryCard, scale: cardScale)
    }

    private func paragraph(_ chip: Text) -> some View {
        sentence(chip).tracking(tracking).font(font).foregroundStyle(.secondary)
            .lineHeight(.multiple(factor: 1.2))
            .fixedSize(horizontal: false, vertical: true)
    }

    private func glyph(_ chip: SummaryChip) -> Text {
        let image = Text(Image(decorative: chip.style.glyph, bundle: SummaryChip.glyphBundle))
        return switch chip.style.tone {
        case .category(let color): image.foregroundStyle(color)
        case .label: image.foregroundStyle(.primary)
        }
    }

    /// The capsule form: one unbreakable run with padding inside the text, because a renderer cannot change layout.
    /// Its tracking is 0, which also keeps the edge kerning: the sentence tracking would replace it.
    private func capsule(_ chip: SummaryChip) -> Text {
        let glued = SummaryChip.capsuleName(chip.name)
        let edge = Text(verbatim: "\u{00A0}").kerning(padding)
        let name = Text(verbatim: glued).foregroundStyle(.primary)
        return Text("\(edge)\(glyph(chip))\u{00A0}\(name)\(edge)").tracking(0).font(chipFont)
            .customAttribute(ChipMark(tone: chip.style.tone))
    }

    /// The plain form: the glyph stays with the first word, and the name can wrap.
    private func plain(_ chip: SummaryChip) -> Text {
        Text("\(glyph(chip))\u{00A0}\(Text(verbatim: chip.name).foregroundStyle(.primary))")
    }
}

struct ChipMark: TextAttribute {
    let tone: SummaryChip.Tone
}

/// Draws one capsule behind the chip runs of a line, never taller than the line. Layout stays native.
struct ChipRenderer: TextRenderer {
    let colorScheme: ColorScheme

    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        let chipLines = layout.filter { line in line.contains { $0[ChipMark.self] != nil } }.count
        for line in layout {
            let runs = line.filter { $0[ChipMark.self] != nil }
            if chipLines == 1, let first = runs.first, let tone = first[ChipMark.self]?.tone {
                let union = runs.dropFirst().reduce(first.typographicBounds.rect) {
                    $0.union($1.typographicBounds.rect)
                }
                let rect = union.intersection(line.typographicBounds.rect)
                let capsule = Path(roundedRect: rect, cornerRadius: rect.height / 2, style: .continuous)
                switch tone {
                case .category(let color):
                    context.fill(capsule, with: .color(color.opacity(colorScheme == .dark ? 0.22 : 0.14)))
                case .label:
                    context.fill(capsule, with: .style(.fill.tertiary))
                }
            }
            context.draw(line)
        }
    }
}

/// Reports the width of the chip and its punctuation as the ideal width, so `ViewThatFits` keeps the capsule form
/// exactly when the chip fits on one line.
struct ChipFitLayout: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard proposal.width == nil else { return subviews[0].sizeThatFits(proposal) }
        let width = subviews[1].sizeThatFits(.unspecified).width
        return CGSize(
            width: width, height: subviews[0].sizeThatFits(ProposedViewSize(width: width, height: nil)).height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews[0].place(at: bounds.origin, proposal: ProposedViewSize(width: bounds.width, height: bounds.height))
        subviews[1].place(at: bounds.origin, proposal: .zero)
    }
}
