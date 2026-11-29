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
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var memory = ChipMemory()
    @State private var progress = 1.0

    public init(chip: SummaryChip?, trailing: String = "", size: Size = .lead, sentence: @escaping (Text) -> Text) {
        self.chip = chip
        self.trailing = trailing
        self.size = size
        self.sentence = sentence
    }

    public var body: some View {
        let entry = ChipEntry(chip: chip, trailing: trailing, sentence: sentence)
        let leaving = memory.note(entry, animated: !reduceMotion)
        ChipCastPair(progress: memory.pending ? 0 : progress, leaving: leaving, arriving: entry, size: size)
            .onChange(of: chip) {
                guard memory.pending else { return }
                memory.pending = false
                progress = 0
                withAnimation(Motion.settle(Motion.long)) { progress = 1 }
            }
    }
}

struct ChipEntry {
    let chip: SummaryChip?
    let trailing: String
    let sentence: (Text) -> Text
}

final class ChipMemory {
    private var current: ChipEntry?
    private var leaving: ChipEntry?
    var pending = false

    func note(_ entry: ChipEntry, animated: Bool) -> ChipEntry? {
        if let current, current.chip != entry.chip {
            leaving = animated ? current : nil
            pending = animated
        }
        current = entry
        return leaving
    }
}

private struct ChipCastPair: View, Animatable {
    var progress: Double
    let leaving: ChipEntry?
    let arriving: ChipEntry
    let size: SummarySentence.Size

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        let casting = progress < 1 && leaving != nil
        ZStack(alignment: .topLeading) {
            if casting, let leaving {
                SummarySentenceText(entry: leaving, size: size, cast: LumenChipCast(role: .leaving, ease: progress))
                    .accessibilityHidden(true)
                    .transition(.identity)
            }
            SummarySentenceText(
                entry: arriving, size: size, cast: casting ? LumenChipCast(role: .arriving, ease: progress) : .rest)
        }
    }
}

private struct SummarySentenceText: View {
    let entry: ChipEntry
    let size: SummarySentence.Size
    let cast: LumenChipCast
    @Environment(\.self) private var environment
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityDimFlashingLights) private var dimFlashing
    @Environment(\.displayScale) private var displayScale
    @Environment(\.lumenLight) private var light
    @ScaledMetric(relativeTo: .title2) private var leadScale: CGFloat = 1
    @ScaledMetric(relativeTo: .title3) private var cardScale: CGFloat = 1

    var body: some View {
        if let chip = entry.chip {
            ViewThatFits(in: .horizontal) {
                ChipFitLayout {
                    paragraph(capsule(chip)).textRenderer(renderer(chip))
                    Text("\(capsule(chip))\(entry.trailing)").tracking(tracking).font(font).fixedSize().hidden()
                }
                paragraph(plain(chip)).opacity(cast.plain)
            }
        } else {
            paragraph(Text(verbatim: "")).opacity(cast.plain)
        }
    }

    private var style: VeyrandiTypography.Style { size == .lead ? .summary : .summaryCard }
    private var font: Font { VeyrandiTypography.font(style) }
    private var scale: CGFloat { size == .lead ? leadScale : cardScale }
    private var tracking: CGFloat { VeyrandiTypography.tracking(style, scale: scale) }
    private var unit: CGFloat { (VeyrandiTypography.specification(of: style).size ?? 22) * scale }

    private var form: LumenChipPaint.Form {
        .select(increasedContrast: contrast == .increased, reduceTransparency: reduceTransparency)
    }

    private func paragraph(_ chip: Text) -> some View {
        entry.sentence(chip).tracking(tracking).font(font).foregroundStyle(
            Color("ShellSecondaryLabel", bundle: .module)
        )
        .lineHeight(.multiple(factor: 1.2))
        .fixedSize(horizontal: false, vertical: true)
    }

    private func renderer(_ chip: SummaryChip) -> ChipRenderer {
        var motion = cast
        motion.calm = dimFlashing
        var night = environment
        night.colorScheme = .dark
        let paint: LumenChipPaint =
            switch chip.style.tone {
            case .category(let color):
                LumenChipPaint(
                    form: form, dark: colorScheme == .dark, body: color, lit: Color(color.resolve(in: night)),
                    pixel: 1 / displayScale, cast: motion)
            case .label:
                LumenChipPaint(
                    form: form, dark: colorScheme == .dark,
                    body: Color("OverviewCategoryUncat", bundle: SummaryChip.glyphBundle), lit: nil,
                    pixel: 1 / displayScale, cast: motion)
            }
        return ChipRenderer(paint: paint, light: light, unit: unit)
    }

    private func capsule(_ chip: SummaryChip) -> Text {
        let open: Bool = if case .category = chip.style.tone { form == .lit } else { false }
        let mark = ChipRenderer.mark(chip.style.glyph)
        let gap = Text(verbatim: "\u{00A0}").kerning(LumenChipPlan.gap * unit)
        let name = Text(verbatim: SummaryChip.capsuleName(chip.name)).foregroundStyle(Color.primary)
        let edge = Text(verbatim: open ? "" : "\u{00A0}").kerning(LumenChipPlan.edge * unit)
        return Text("\(mark)\(gap)\(name)\(edge)").tracking(0).customAttribute(ChipMark())
    }

    private func plain(_ chip: SummaryChip) -> Text {
        let image = Text(Image(decorative: chip.style.glyph, bundle: SummaryChip.glyphBundle))
        let glyph =
            switch chip.style.tone {
            case .category(let color): image.foregroundStyle(color)
            case .label: image.foregroundStyle(Color.primary)
            }
        return Text("\(glyph)\u{00A0}\(Text(verbatim: chip.name).foregroundStyle(Color.primary))")
    }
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
