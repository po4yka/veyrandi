#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativeRuleTile: View {
        let mark: NativeRuleMark
        var lift = 0.0
        var open = false
        var side = NativeRulePassage.mark
        @Environment(\.nativePalette) private var palette

        private static let shape = RoundedRectangle(cornerRadius: Lumen.innerRadius * 0.8, style: .continuous)

        var body: some View {
            let tint = open ? Lumen.secondaryInk : Lumen.tint(palette)
            glyph
                .foregroundStyle(open ? Lumen.secondaryInk : Color.primary)
                .dynamicTypeSize(...LumenAccountMonogram.largest)
                .frame(width: side, height: side)
                .background {
                    if open {
                        Self.shape.fill(Lumen.card)
                        Self.shape.strokeBorder(
                            tint, style: .init(lineWidth: LumenThreadPaint.line, dash: LumenThreadPaint.dash))
                    } else {
                        Self.shape.fill(LumenTile(color: tint))
                        Self.shape.fill(tint.opacity(0.2 * lift))
                    }
                }
                .scaleEffect(1 + 0.08 * lift)
                .accessibilityHidden(true)
        }

        @ViewBuilder private var glyph: some View {
            switch mark {
            case .letters(let text):
                Text(verbatim: text).font(Font.allo(.footnote, weight: .medium))
                    .lineLimit(1).minimumScaleFactor(0.7).padding(.horizontal, 4)
            case .symbol(let name): Image(systemName: name).font(.footnote.weight(.medium))
            }
        }
    }

    struct NativeRuleDisc: View {
        let outcome: NativeRuleSummary.Outcome?
        var fill = 1.0
        var side = NativeRulePassage.mark
        @ScaledMetric(relativeTo: .footnote) private var glyphSize: CGFloat = 21

        var body: some View {
            let style = NativeEntityStyle(outcome?.identity ?? .uncategorized)
            let ink = outcome == nil ? Lumen.secondaryInk : style.disc
            ZStack {
                Circle().fill(Lumen.card)
                Circle().strokeBorder(
                    ink,
                    style: .init(lineWidth: LumenThreadPaint.line, dash: outcome == nil ? LumenThreadPaint.dash : [])
                )
                glyph(style).foregroundStyle(ink)
                ZStack {
                    Circle().fill(style.disc)
                    glyph(style).foregroundStyle(style.onDisc)
                }
                .mask { Circle().scale(outcome == nil ? 0 : fill) }
            }
            .dynamicTypeSize(...LumenAccountMonogram.largest)
            .frame(width: side, height: side)
            .accessibilityHidden(true)
        }

        @ViewBuilder private func glyph(_ style: NativeEntityStyle) -> some View {
            if let symbol = outcome == nil ? "tag" : outcome?.symbol {
                Image(systemName: symbol).font(.footnote.weight(.medium))
            } else {
                Image(style.glyph, bundle: .presentation).font(.system(size: min(glyphSize, side * 0.72)))
                    .imageScale(.small)
            }
        }
    }

    struct NativeRuleThread: View {
        let marks: [NativeRuleMark]
        let outcome: NativeRuleSummary.Outcome?
        var active = true
        var passes = 0

        var body: some View {
            KeyframeAnimator(initialValue: 1.0, trigger: passes) { time in
                GeometryReader { proxy in
                    frame(.init(gates: marks.count, width: proxy.size.width, time: time))
                }
            } keyframes: { _ in
                KeyframeTrack {
                    MoveKeyframe(0)
                    LinearKeyframe(1, duration: Motion.seconds(Motion.lumenDuration))
                }
            }
            .frame(height: NativeRulePassage.mark)
            .accessibilityHidden(true)
        }

        private var whole: Bool { active && outcome != nil }

        private func frame(_ passage: NativeRulePassage) -> some View {
            ZStack {
                NativeRuleLine(
                    passage: passage, whole: whole,
                    color: NativeEntityStyle(outcome?.identity ?? .uncategorized).disc
                )
                .padding(.leading, -NativeRulePassage.lead)
                HStack(spacing: NativeRulePassage.gap) {
                    ForEach(Array(marks.enumerated()), id: \.offset) { gate, mark in
                        NativeRuleTile(mark: mark, lift: passage.lift(gate), open: outcome == nil)
                    }
                    Spacer(minLength: 0)
                    NativeRuleDisc(outcome: outcome, fill: whole ? passage.fill : 0)
                }
            }
        }
    }

    private struct NativeRuleLine: View {
        let passage: NativeRulePassage
        let whole: Bool
        let color: Color
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .body) private var line = LumenThreadPaint.line

        var body: some View {
            let paint = LumenThreadPaint(
                tint: Lumen.tint(palette), dark: colorScheme == .dark, plain: contrast == .increased, line: line)
            Canvas { [passage, whole, color] context, size in
                context.translateBy(x: NativeRulePassage.lead, y: size.height / 2)
                func thread(_ start: Double, _ end: Double) -> Path {
                    Path {
                        $0.move(to: .init(x: start, y: 0)); $0.addLine(to: .init(x: end, y: 0))
                    }
                }
                let quiet = GraphicsContext.Shading.color(paint.ink.opacity(paint.dim))
                let track = thread(-NativeRulePassage.lead, passage.goal)
                guard whole else {
                    context.stroke(
                        track, with: quiet, style: .init(lineWidth: paint.weight(), dash: LumenThreadPaint.dash))
                    return
                }
                let lit = paint.style(lit: true)
                context.stroke(track, with: quiet, style: paint.style())
                context.stroke(
                    thread(passage.turn, passage.goal), with: .color(color.opacity(passage.drained)), style: lit)
                if passage.painted > passage.turn {
                    context.stroke(thread(passage.turn, passage.painted), with: .color(color), style: lit)
                }
                if let tail = passage.tail {
                    context.stroke(thread(tail.lowerBound, tail.upperBound), with: .color(paint.tint), style: lit)
                }
                guard passage.moving else { return }
                paint.head(
                    at: .init(x: passage.record, y: 0), color: paint.tint.mix(with: color, by: passage.sorted),
                    in: &context)
            }
            .flipsForRightToLeftLayoutDirection(true)
            .allowsHitTesting(false)
        }
    }
#endif
