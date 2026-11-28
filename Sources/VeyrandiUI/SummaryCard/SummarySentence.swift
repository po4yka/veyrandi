public import SwiftUI

public struct SummarySentence: View {
    public enum Size: Hashable, Sendable {
        case lead
        case card
    }

    let chip: SummaryChip?
    let trailing: String
    let size: Size
    let sentence: (Text) -> Text
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.summaryChipTreatment) private var treatment
    @Environment(\.lumenLight) private var light
    @Environment(\.lumenGemBoost) private var boost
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
                    paragraph(capsule(chip))
                        .textRenderer(
                            ChipRenderer(colorScheme: colorScheme, treatment: treatment, light: light, boost: boost))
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
        sentence(chip).tracking(tracking).font(font).foregroundStyle(Color("ShellSecondaryLabel", bundle: .module))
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

    private func capsule(_ chip: SummaryChip) -> Text {
        let glued = SummaryChip.capsuleName(chip.name)
        let edge = Text(verbatim: "\u{00A0}").kerning(padding)
        let name = Text(verbatim: glued).foregroundStyle(.primary)
        let mark =
            treatment != .flat
            ? Text(Image(decorative: chip.style.glyph, bundle: SummaryChip.glyphBundle))
                .foregroundStyle(Color("OverviewOnIdentity", bundle: SummaryChip.glyphBundle))
                .customAttribute(ChipGlyphMark())
            : glyph(chip)
        return Text("\(edge)\(mark)\u{00A0}\(name)\(edge)").tracking(0).font(chipFont)
            .customAttribute(ChipMark(tone: chip.style.tone))
    }

    private func plain(_ chip: SummaryChip) -> Text {
        Text("\(glyph(chip))\u{00A0}\(Text(verbatim: chip.name).foregroundStyle(.primary))")
    }
}

struct ChipMark: TextAttribute {
    let tone: SummaryChip.Tone
}

struct ChipGlyphMark: TextAttribute {}

public enum SummaryChipTreatment: Hashable, Sendable {
    case sticker, flat, gem
}

extension EnvironmentValues {
    @Entry public var summaryChipTreatment: SummaryChipTreatment = .sticker
}

struct ChipRenderer: TextRenderer {
    let colorScheme: ColorScheme
    var treatment = SummaryChipTreatment.sticker
    var light = CGVector(dx: 0.26, dy: 0.97)
    var boost = 1.0

    var displayPadding: EdgeInsets { .init(top: 6, leading: 6, bottom: 8, trailing: 6) }

    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        let chipLines = layout.filter { line in line.contains { $0[ChipMark.self] != nil } }.count
        for line in layout {
            let runs = line.filter { $0[ChipMark.self] != nil }
            let drawn = chipLines == 1 ? runs.first?[ChipMark.self]?.tone : nil
            if let tone = drawn, let first = runs.first {
                let union = runs.dropFirst().reduce(first.typographicBounds.rect) {
                    $0.union($1.typographicBounds.rect)
                }
                let rect = union.intersection(line.typographicBounds.rect)
                let capsule = Path(roundedRect: rect, cornerRadius: rect.height / 2, style: .continuous)
                let peak = colorScheme == .dark ? 0.22 : 0.14
                let glyph = line.first { $0[ChipGlyphMark.self] != nil }
                switch tone {
                case .category(let color):
                    if treatment == .gem, let glyph {
                        context.fill(
                            capsule,
                            with: LumenGemPaint.caustic(
                                color, peak: min(peak * boost, 1), far: peak * LumenGemPaint.floor, tile: tile(glyph),
                                light: light))
                    } else {
                        context.fill(capsule, with: .color(color.opacity(peak)))
                    }
                case .label:
                    context.fill(capsule, with: .style(.fill.tertiary))
                }
            }
            for run in line {
                if treatment != .flat, let tone = drawn, run[ChipGlyphMark.self] != nil {
                    drawSticker(run, tone: tone, in: context)
                } else {
                    context.draw(run)
                }
            }
        }
    }

    private func tile(_ run: Text.Layout.Run) -> CGRect {
        let box = run.typographicBounds.rect
        let side = box.height * 0.92
        return CGRect(x: box.midX - side / 2, y: box.midY - side / 2, width: side, height: side)
    }

    private func drawSticker(_ run: Text.Layout.Run, tone: SummaryChip.Tone, in context: GraphicsContext) {
        let tile = tile(run)
        let side = tile.width
        let shape = Path(roundedRect: tile, cornerRadius: side * 0.34, style: .continuous)
        var tilted = context
        tilted.translateBy(x: tile.midX, y: tile.midY)
        tilted.rotate(by: .degrees(NativeStickerStyle.tilt))
        tilted.translateBy(x: -tile.midX, y: -tile.midY)
        let color: Color =
            switch tone {
            case .category(let color): color
            case .label: Color("OverviewCategoryUncat", bundle: SummaryChip.glyphBundle)
            }
        var shadowed = tilted
        if colorScheme == .light, treatment == .sticker {
            shadowed.addFilter(
                // swiftlint:disable:next native_shadow
                .shadow(
                    color: .black.opacity(NativeStickerStyle.shadowOpacity), radius: NativeStickerStyle.shadowRadius,
                    y: NativeStickerStyle.shadowOffset))
        }
        shadowed.fill(shape, with: .color(color))
        if treatment == .gem {
            tilted.stroke(
                shape, with: LumenGemPaint.rim(tile: tile, light: light, dark: colorScheme == .dark), lineWidth: 1)
        } else {
            tilted.stroke(
                shape, with: .color(NativeStickerStyle.keyline), lineWidth: NativeStickerStyle.keylineWidth)
        }
        tilted.translateBy(x: tile.midX, y: tile.midY)
        tilted.scaleBy(x: NativeStickerStyle.glyphScale, y: NativeStickerStyle.glyphScale)
        tilted.translateBy(x: -tile.midX, y: -tile.midY)
        tilted.draw(run)
    }
}

enum NativeStickerStyle {
    static let tilt = -6.0
    static let shadowOpacity = 0.28
    static let shadowOffset: CGFloat = 3
    static let shadowRadius: CGFloat = 3
    static let keylineWidth: CGFloat = 1.5
    static let glyphScale: CGFloat = 0.68

    static var keyline: Color { Color("OverviewOnIdentity", bundle: SummaryChip.glyphBundle) }
}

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
