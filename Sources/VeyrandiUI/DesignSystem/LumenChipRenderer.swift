import SwiftUI
import VeyrandiPresentation

struct ChipMark: TextAttribute {}

struct ChipGlyphMark: TextAttribute {
    var drop = LumenChipPlan.glyphDrop
}

struct PeriodMark: TextAttribute {}

extension Color {
    static let lumenNeutralFill = Color("ShellSecondaryLabel", bundle: .presentation).opacity(0.18)
}

struct PeriodRenderer: TextRenderer {
    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        for line in layout {
            Self.ground(line, in: context)
            for run in line { context.draw(run) }
        }
    }

    static func ground(_ line: Text.Layout.Line, in context: GraphicsContext) {
        let runs = line.filter { $0[PeriodMark.self] != nil }
        guard let first = runs.first else { return }
        let box = runs.dropFirst().reduce(first.typographicBounds.rect) { $0.union($1.typographicBounds.rect) }
        context.fill(Capsule().path(in: box), with: .color(.lumenNeutralFill))
    }
}

struct ChipRenderer: TextRenderer {
    let paint: LumenChipPaint
    let light: CGVector
    let unit: CGFloat
    let mirrored: Bool

    var displayPadding: EdgeInsets {
        let side = mirrored ? 0 : max(8, unit * 0.45)
        return .init(top: 8, leading: side, bottom: 8, trailing: side)
    }

    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        var passed = false
        for line in layout {
            PeriodRenderer.ground(line, in: context)
            let runs = line.filter { $0[ChipMark.self] != nil }
            guard let glyph = runs.first(where: { $0[ChipGlyphMark.self] != nil }), let first = runs.first else {
                for run in line { other(run, late: passed, in: context) }
                continue
            }
            let union = runs.dropFirst().reduce(first.typographicBounds.rect) { $0.union($1.typographicBounds.rect) }
            let plan = LumenChipPlan(
                glyph: glyph.typographicBounds.rect, runs: union, baseline: glyph.typographicBounds.origin.y,
                light: light, unit: unit)
            let span = line.reduce(plan.length) { reach, run in
                let box = run.typographicBounds.rect
                let far = plan.direction > 0 ? box.maxX : box.minX
                return max(reach, (far - plan.center.x) * plan.direction)
            }
            paint.ground(plan, in: context)
            for run in line where run[ChipGlyphMark.self] == nil {
                let chip = run[ChipMark.self] != nil
                let after = (run.typographicBounds.rect.midX - plan.center.x) * plan.direction > 0
                if chip || after {
                    wipe(run, plan: plan, span: span, lens: chip, in: context)
                } else {
                    other(run, late: false, in: context)
                }
            }
            paint.bead(plan, glyph: glyph, in: context)
            passed = true
        }
    }

    private func other(_ run: Text.Layout.Run, late: Bool, in context: GraphicsContext) {
        let shown = late ? paint.cast.later : paint.cast.others
        guard shown < 1 else { return context.draw(run) }
        guard shown > 0.01 else { return }
        var copy = context
        copy.opacity = shown
        copy.addFilter(.blur(radius: (1 - shown) * 2))
        copy.draw(run)
    }

    private func wipe(
        _ run: Text.Layout.Run, plan: LumenChipPlan, span: CGFloat, lens: Bool, in context: GraphicsContext
    ) {
        let cast = paint.cast
        guard cast.role != .rest else { return context.draw(run) }
        let front = cast.front(span: span)
        for slice in run {
            let box = slice.typographicBounds.rect
            let place = abs(box.midX - plan.center.x)
            let shown = cast.shown(at: place, span: span)
            guard shown > 0.01 else { continue }
            var copy = context
            copy.opacity = shown
            if shown < 1 { copy.addFilter(.blur(radius: (1 - shown) * 3)) }
            if cast.role == .leaving {
                copy.translateBy(x: plan.direction * 6 * (1 - shown), y: 0)
            } else {
                let bump = lens && !cast.calm ? max(0, 1 - abs(front - place) / 40) * (1 - cast.flow) : 0
                copy.translateBy(x: box.midX, y: box.midY + 3 * (1 - shown))
                copy.scaleBy(x: 1 + 0.1 * bump, y: 1 + 0.1 * bump)
                copy.translateBy(x: -box.midX, y: -box.midY)
            }
            copy.draw(slice)
        }
    }
}

@MainActor extension ChipRenderer {
    static func mark(_ style: SummaryChip.Style, unit: CGFloat) -> Text {
        glyph(style, unit: unit)
            .fontWeight(.bold)
            .foregroundStyle(Color("OverviewOnIdentity", bundle: SummaryChip.glyphBundle))
            .customAttribute(ChipGlyphMark(drop: style.service == nil ? LumenChipPlan.glyphDrop : 0))
    }

    static func glyph(_ style: SummaryChip.Style, unit: CGFloat) -> Text {
        guard let service = style.service else {
            return Text(Image(decorative: style.glyph, bundle: SummaryChip.glyphBundle))
        }
        let side = unit * LumenChipPlan.glyphInk
        return Text(NativeServiceGlyph.image(service, side: side))
            .baselineOffset((unit * LumenChipPlan.capHeight - side) / 2)
    }
}
