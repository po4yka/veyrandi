#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiCore

    struct LumenLabChipRenderer: TextRenderer {
        let paint: LumenLabChipPaint
        let light: CGVector
        let metrics: LumenLabChipMetrics

        var displayPadding: EdgeInsets { .init(top: 8, leading: 8, bottom: 8, trailing: 8) }

        func draw(layout: Text.Layout, in context: inout GraphicsContext) {
            for line in layout {
                let runs = line.filter { $0[ChipMark.self] != nil }
                guard let glyph = runs.first(where: { $0[ChipGlyphMark.self] != nil }), let first = runs.first else {
                    for run in line { side(run, after: false, plan: nil, in: context) }
                    continue
                }
                let union = runs.dropFirst().reduce(first.typographicBounds.rect) {
                    $0.union($1.typographicBounds.rect)
                }
                let plan = LumenLabChipPlan(
                    glyph: glyph.typographicBounds.rect, runs: union, baseline: glyph.typographicBounds.origin.y,
                    light: light, metrics: metrics)
                paint.ground(plan, in: context)
                var passed = false
                for run in line where run[ChipGlyphMark.self] == nil {
                    if run[ChipMark.self] != nil {
                        passed = true
                        name(run, plan: plan, in: context)
                    } else {
                        side(run, after: passed, plan: plan, in: context)
                    }
                }
                paint.gem(plan, glyph: glyph, in: context)
            }
        }
    }

    struct LumenLabChipSentence: View {
        let chip: SummaryChip
        let look: LumenLabChipLook
        let light: CGVector
        let lead: String
        let amount: String
        var full = false
        var gem = LumenLabChipGem.tilted
        var tuned = false
        var bead = false
        var motion = LumenLabChipMotion.rest
        @Environment(\.self) private var environment
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.displayScale) private var displayScale
        @ScaledMetric(relativeTo: .title2) private var small: CGFloat = 19
        @ScaledMetric(relativeTo: .title2) private var large: CGFloat = 22
        @ScaledMetric(relativeTo: .title2) private var scale: CGFloat = 1

        var body: some View {
            let glyph = Text(Image(decorative: chip.style.glyph, bundle: SummaryChip.glyphBundle))
                .fontWeight(gem == .tilted || tuned ? .bold : .semibold)
                .foregroundStyle(
                    gem == .soft && colorScheme == .light
                        ? tile.mix(with: .black, by: 0.22)
                        : Color("OverviewOnIdentity", bundle: SummaryChip.glyphBundle)
                )
                .customAttribute(ChipGlyphMark())
            let name = Text(verbatim: SummaryChip.capsuleName(chip.name)).foregroundStyle(Color.primary)
            let size = full ? large : small
            let gap = Text(verbatim: "\u{00A0}").kerning(tuned ? -3.2 * size / 22 : -1.5 * scale)
            let edge = Text(verbatim: "\u{00A0}").kerning(1.4 * scale)
            let capsule = Text("\(glyph)\(gap)\(name)\(edge)").tracking(0)
                .font(VeyrandiTypography.font(full ? .summary : .summaryChip))
                .customAttribute(ChipMark(tone: chip.style.tone))
            let money = Text(verbatim: amount).foregroundStyle(Color.primary).monospacedDigit()
            Text("\(Text(verbatim: lead)) \(capsule) \(money).")
                .tracking(VeyrandiTypography.tracking(.summary, scale: scale))
                .font(VeyrandiTypography.font(.summary))
                .foregroundStyle(Lumen.secondaryInk)
                .lineHeight(.multiple(factor: 1.2))
                .fixedSize(horizontal: false, vertical: true)
                .textRenderer(renderer(size: size))
        }

        private func renderer(size: CGFloat) -> LumenLabChipRenderer {
            var paint = LumenLabChipPaint(
                look: look, dark: colorScheme == .dark, body: tile, lit: lit, pixel: 1 / displayScale, kind: gem)
            paint.bead = bead
            paint.motion = motion
            return LumenLabChipRenderer(
                paint: paint, light: light,
                metrics: LumenLabChipMetrics(unit: size, inset: full ? 0.2 : LumenLabChipPlan.pad, tuned: tuned))
        }

        private var tile: Color {
            switch chip.style.tone {
            case .category(let color): color
            case .label: Color("OverviewCategoryUncat", bundle: SummaryChip.glyphBundle)
            }
        }

        private var lit: Color? {
            guard case .category(let color) = chip.style.tone else { return nil }
            var night = environment
            night.colorScheme = .dark
            return Color(color.resolve(in: night))
        }
    }
#endif
