#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiCore

    struct LumenLabChipMotion: Sendable, Equatable {
        static let rest = LumenLabChipMotion()
        static let swap = 1.0
        static let done = 2.0

        var amount = 1.0
        var flood = 0.0
        var flip = 1.0
        var reveal: Double?
        var fade = 1.0

        init() {}

        init(cast progress: Double) {
            let leave = min(max(progress, 0), 1)
            let arrive = min(max(progress - Self.swap, 0), 1)
            if progress < Self.swap {
                amount = 1 - leave
                fade = 1 - leave
                flip = 1 - max(0, (leave - 0.4) / 0.6)
            } else {
                amount = arrive
                reveal = arrive
                flip = min(arrive / 0.35, 1)
            }
        }
    }

    extension LumenLabChipPaint {
        func identity(_ plan: LumenLabChipPlan, capsule: Path, in context: GraphicsContext) {
            guard let lit else { return context.fill(capsule, with: .style(.fill.tertiary)) }
            var clipped = context
            clipped.clip(to: capsule)
            let amount = min(max(motion.amount, 0), 1)
            guard amount > 0.02 else { return }
            let start = CGPoint(x: plan.gem.midX, y: plan.capsule.midY)
            let end = CGPoint(x: plan.trail, y: plan.capsule.midY)
            let strength = look == .trail ? 1.0 : (look == .threads ? 0.5 : 0.12)
            let top = min(peak * 1.15, 1) * strength
            let tail = top * 0.6 * motion.flood
            let reach = min(amount, 0.98)
            let stops: [Gradient.Stop] = [
                .init(color: lit.opacity(top), location: 0),
                .init(color: lit.opacity(tail + (top - tail) * 0.42), location: reach * 0.5),
                .init(color: lit.opacity(tail), location: reach),
                .init(color: lit.opacity(tail), location: 1),
            ]
            clipped.fill(capsule, with: .linearGradient(Gradient(stops: stops), startPoint: start, endPoint: end))
            if look != .trail { threads(plan, lit: lit, amount: amount, in: clipped) }
        }

        private func threads(_ plan: LumenLabChipPlan, lit: Color, amount: Double, in context: GraphicsContext) {
            let lengths: [CGFloat] = [0.7, 0.88, 1, 0.88, 0.7]
            let weight = max(1, plan.unit / 22)
            let span = plan.trail - plan.gem.midX
            let strong = look == .comb ? 0.95 : 0.7
            for (index, length) in lengths.enumerated() {
                let level = plan.capsule.midY + CGFloat(index - 2) * plan.capsule.height * 0.15
                let start = CGPoint(x: plan.gem.midX, y: level)
                let end = CGPoint(x: plan.gem.midX + span * length * amount, y: level)
                var line = Path()
                line.move(to: start)
                line.addLine(to: end)
                context.stroke(
                    line,
                    with: .linearGradient(
                        Gradient(colors: [lit.opacity(strong), lit.opacity(strong * motion.flood * 0.5)]),
                        startPoint: start, endPoint: end),
                    style: StrokeStyle(lineWidth: weight, lineCap: .round))
            }
        }

        func refraction(_ plan: LumenLabChipPlan, shape: Path, tile: CGRect, in context: GraphicsContext) {
            var inner = context
            inner.clip(to: shape)
            let tone = dark ? Color.white : (lit ?? .white)
            let center = CGPoint(
                x: tile.midX + plan.light.dx * tile.width * 0.42, y: tile.midY + plan.light.dy * tile.width * 0.42)
            inner.fill(
                shape,
                with: .radialGradient(
                    Gradient(colors: [tone.opacity(dark ? 0.6 : 0.8), tone.opacity(0)]), center: center,
                    startRadius: 0, endRadius: tile.width * 0.5))
        }
    }

    extension LumenLabChipRenderer {
        func name(_ run: Text.Layout.Run, plan: LumenLabChipPlan, in context: GraphicsContext) {
            let motion = paint.motion
            guard motion.reveal != nil || motion.fade < 1 else { return context.draw(run) }
            let length = max(abs(plan.trail - plan.gem.midX), 1)
            for slice in run {
                let place = abs(slice.typographicBounds.rect.midX - plan.gem.midX) / length
                let shown = motion.reveal.map { min(max(($0 * 1.3 - place) / 0.3, 0), 1) } ?? motion.fade
                guard shown > 0.01 else { continue }
                var copy = context
                copy.opacity = shown
                if shown < 1 { copy.addFilter(.blur(radius: (1 - shown) * 3)) }
                copy.draw(slice)
            }
        }
    }

    struct LumenLabChipSample: Sendable {
        let color: CategoryColor
        let name: String
        let glyph: String
        let amount: String

        var chip: SummaryChip {
            SummaryChip(kind: .category(EntityID(), color: OverviewColors.category(color)), name: name, glyph: glyph)
        }
    }

    struct LumenLabChipCast: View, Animatable {
        var progress: Double
        let from: Int
        let target: Int
        let light: CGVector
        var lead = "Went to"

        static let chips = [
            LumenLabChipSample(color: .housing, name: "Housing", glyph: "house", amount: "752,50\u{00A0}€"),
            LumenLabChipSample(
                color: .groceries, name: "Groceries", glyph: "shopping-basket", amount: "310,00\u{00A0}€"),
            LumenLabChipSample(color: .eating, name: "Eating out", glyph: "utensils", amount: "184,20\u{00A0}€"),
        ]

        var animatableData: Double {
            get { progress }
            set { progress = newValue }
        }

        var body: some View {
            let item = Self.chips[(progress < LumenLabChipMotion.swap ? from : target) % Self.chips.count]
            LumenLabChipSentence(
                chip: item.chip, look: .trail, light: light, lead: lead, amount: item.amount, full: true, gem: .round,
                tuned: true,
                bead: true, motion: LumenLabChipMotion(cast: progress))
        }
    }

    struct LumenLabChipMotionPage: View {
        let light: CGVector
        @State private var step = 0
        @State private var progress = LumenLabChipMotion.done
        @State private var held = false

        var body: some View {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(verbatim: "Motion 1. The category changes: a new cast").font(.caption)
                        .foregroundStyle(Lumen.secondaryInk)
                    LumenLabChipCast(progress: progress, from: step, target: step + 1, light: light)
                    Button {
                        if progress >= LumenLabChipMotion.done { step += 1 }
                        progress = 0
                        withAnimation(Motion.settle(Motion.fast)) {
                            progress = LumenLabChipMotion.swap
                        } completion: {
                            withAnimation(Motion.settle(Motion.medium)) { progress = LumenLabChipMotion.done }
                        }
                    } label: {
                        Text(verbatim: "Change the category")
                    }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("lumenLab.chip.cast")
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text(verbatim: "Storyboard of the new cast: 0 to 1 is the leave, 1 to 2 is the arrive").font(
                        .caption
                    )
                    .foregroundStyle(Lumen.secondaryInk)
                    ForEach([0, 0.4, 0.8, 1, 1.15, 1.35, 1.65, 2], id: \.self) { value in
                        LumenLabChipCast(progress: value, from: 0, target: 1, light: light)
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text(verbatim: "Motion 2. The hero is held: the light fills the capsule").font(.caption)
                        .foregroundStyle(Lumen.secondaryInk)
                    flood(held ? 1 : 0)
                    Toggle(isOn: $held.animation(Motion.settle(Motion.short))) { Text(verbatim: "Hold the hero") }
                        .accessibilityIdentifier("lumenLab.chip.hold")
                    flood(1)
                }
            }
        }

        private func flood(_ value: Double) -> some View {
            var motion = LumenLabChipMotion.rest
            motion.flood = value
            let item = LumenLabChipCast.chips[0]
            return LumenLabChipSentence(
                chip: item.chip, look: .trail, light: light, lead: "Went to", amount: item.amount, full: true,
                gem: .round, tuned: true,
                bead: true, motion: motion)
        }
    }
#endif
