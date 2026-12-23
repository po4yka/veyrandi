#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativeRuleTile: View {
        let mark: NativeRuleMark
        var lift = 0.0
        var open = false
        @Environment(\.nativePalette) private var palette

        private static let shape = RoundedRectangle(cornerRadius: Lumen.innerRadius * 0.8, style: .continuous)

        var body: some View {
            let tint = open ? Lumen.secondaryInk : Color(ShellTint.assetName(for: palette), bundle: .presentation)
            glyph
                .foregroundStyle(tint)
                .dynamicTypeSize(...LumenAccountMonogram.largest)
                .frame(width: NativeRulePassage.mark, height: NativeRulePassage.mark)
                .background {
                    if open {
                        Self.shape.fill(Lumen.card)
                        Self.shape.strokeBorder(tint, style: .init(lineWidth: 1, dash: NativeChartStyle.dash))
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
                Text(verbatim: text).font(Font.allo(text.count > 2 ? .caption2 : .footnote, weight: .medium))
                    .lineLimit(1).minimumScaleFactor(0.7).padding(.horizontal, 4)
            case .symbol(let name): Image(systemName: name).font(.footnote.weight(.medium))
            }
        }
    }

    struct NativeRuleDisc: View {
        let outcome: NativeRuleSummary.Outcome?
        var fill = 1.0
        @ScaledMetric(relativeTo: .footnote) private var glyphSize: CGFloat = 21

        var body: some View {
            let style = NativeEntityStyle(outcome?.identity ?? .uncategorized)
            let ink = outcome == nil ? Lumen.secondaryInk : style.disc
            ZStack {
                Circle().fill(Lumen.card)
                Circle().strokeBorder(
                    ink,
                    style: .init(lineWidth: outcome == nil ? 1 : 1.5, dash: outcome == nil ? NativeChartStyle.dash : [])
                )
                glyph(style).foregroundStyle(ink)
                ZStack {
                    Circle().fill(style.disc)
                    glyph(style).foregroundStyle(style.onDisc)
                }
                .mask { Circle().scale(outcome == nil ? 0 : fill) }
            }
            .dynamicTypeSize(...LumenAccountMonogram.largest)
            .frame(width: NativeRulePassage.mark, height: NativeRulePassage.mark)
            .accessibilityHidden(true)
        }

        @ViewBuilder private func glyph(_ style: NativeEntityStyle) -> some View {
            if let symbol = outcome == nil ? "tag" : outcome?.symbol {
                Image(systemName: symbol).font(.footnote.weight(.medium))
            } else {
                Image(style.glyph, bundle: .presentation).font(.system(size: min(glyphSize, 26))).imageScale(.small)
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
                    LinearKeyframe(1, duration: Motion.seconds(NativeRulePassage.visit))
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
        @Environment(\.colorSchemeContrast) private var contrast

        private static let slip = CGSize(width: 18, height: 12)

        var body: some View {
            Canvas { [passage, whole, color, contrast] context, size in
                context.translateBy(x: NativeRulePassage.lead, y: size.height / 2)
                let quiet = Color.primary.opacity(contrast == .increased ? 0.6 : 0.22)
                func thread(_ start: Double, _ end: Double) -> Path {
                    Path {
                        $0.move(to: .init(x: start, y: 0)); $0.addLine(to: .init(x: end, y: 0))
                    }
                }
                guard whole else {
                    context.stroke(
                        thread(-NativeRulePassage.lead, passage.goal), with: .color(quiet),
                        style: .init(lineWidth: 1.5, dash: [3, 4]))
                    return
                }
                context.stroke(thread(-NativeRulePassage.lead, passage.goal), with: .color(quiet), lineWidth: 2)
                context.stroke(
                    thread(passage.turn, passage.goal), with: .color(color.opacity(passage.drained)), lineWidth: 2)
                context.stroke(thread(passage.turn, passage.painted), with: .color(color), lineWidth: 2)
                guard passage.moving else { return }
                let slip = Path(
                    roundedRect: CGRect(
                        x: passage.record - Self.slip.width / 2, y: -Self.slip.height / 2, width: Self.slip.width,
                        height: Self.slip.height), cornerRadius: Lumen.barRadius)
                context.fill(slip, with: .color(Lumen.secondaryInk.mix(with: color, by: passage.sorted)))
                context.fill(
                    Path(CGRect(x: passage.record - 5, y: -0.75, width: 10, height: 1.5)), with: .color(Lumen.card))
            }
            .flipsForRightToLeftLayoutDirection(true)
            .allowsHitTesting(false)
        }
    }
#endif
