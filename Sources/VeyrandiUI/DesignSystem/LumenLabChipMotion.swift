#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiCore

    struct LumenLabChipMotion: Sendable, Equatable {
        enum Role: Sendable {
            case rest, leaving, arriving
        }

        static let rest = LumenLabChipMotion()
        static let span: CGFloat = 360
        static let soft: CGFloat = 70

        var role = Role.rest
        var ease = 1.0
        var flood = 0.0

        var flow: Double { pow(ease, 1.8) }
        var front: CGFloat { CGFloat(flow) * Self.span }
        var turn: Double { min(flow / 0.6, 1) }
    }

    extension LumenLabChipPaint {
        func identity(_ plan: LumenLabChipPlan, capsule: Path, in context: GraphicsContext) {
            guard let lit else { return context.fill(capsule, with: .style(.fill.tertiary)) }
            var clipped = context
            clipped.clip(to: capsule)
            if motion.role == .arriving {
                let grow = plan.capsule.height * 0.015
                clipped.clip(to: Path(ellipseIn: plan.gem.insetBy(dx: -grow, dy: -grow)), options: .inverse)
            }
            let length = max(abs(plan.trail - plan.gem.midX), 1)
            let strength = look == .trail ? 1.0 : (look == .threads ? 0.5 : 0.12)
            let top = min(peak * 1.15, 1) * strength
            let reach = motion.role == .arriving ? min(max(motion.front / length, 0.02), 1) : 1
            let stops = (0...16).map { step -> Gradient.Stop in
                let place = Double(step) / 16
                return .init(color: lit.opacity(top * level(place, reach: reach, length: length)), location: place)
            }
            clipped.fill(
                capsule,
                with: .linearGradient(
                    Gradient(stops: stops), startPoint: CGPoint(x: plan.gem.midX, y: plan.capsule.midY),
                    endPoint: CGPoint(x: plan.trail, y: plan.capsule.midY)))
            if look != .trail { threads(plan, lit: lit, amount: reach, in: clipped) }
            focus(plan, lit: lit, in: clipped)
            if motion.role == .arriving, look == .trail { crest(plan, lit: lit, length: length, in: clipped) }
        }

        private func level(_ place: Double, reach: Double, length: CGFloat) -> Double {
            let inside = place / reach
            let rest = inside < 0.5 ? 1 - 0.58 * inside / 0.5 : 0.42 * max(0, 1 - (inside - 0.5) / 0.5)
            let tail = 0.6 * motion.flood
            switch motion.role {
            case .rest: return max(rest, tail)
            case .arriving: return place <= reach ? rest * min(Double(motion.front) / 24, 1) : 0
            case .leaving:
                let gate = (place * length - motion.front) / LumenLabChipMotion.soft
                return rest * min(max(gate, 0), 1)
            }
        }

        private func focus(_ plan: LumenLabChipPlan, lit: Color, in context: GraphicsContext) {
            let share: Double =
                switch motion.role {
                case .rest: 1
                case .arriving: motion.flow
                case .leaving: (1 - motion.flow) * (1 - motion.flow)
                }
            guard share > 0.02, look == .trail else { return }
            let bump = motion.role == .arriving ? max(0, 1 - abs(motion.flow - 0.25) / 0.25) : 0
            let tone = lit.mix(with: .white, by: dark ? 0.25 : 0.4)
            var spot = context
            spot.translateBy(x: plan.gem.midX + plan.direction * plan.side * 0.92, y: plan.capsule.midY)
            spot.scaleBy(x: 1 + 0.35 * bump, y: 0.56 * (1 + 0.2 * bump))
            let radius = plan.side * 0.62
            spot.fill(
                Path(ellipseIn: CGRect(x: -radius, y: -radius, width: 2 * radius, height: 2 * radius)),
                with: .radialGradient(
                    Gradient(colors: [tone.opacity((dark ? 0.55 : 0.85) * share), tone.opacity(0)]), center: .zero,
                    startRadius: 0, endRadius: radius))
        }

        private func crest(_ plan: LumenLabChipPlan, lit: Color, length: CGFloat, in context: GraphicsContext) {
            guard motion.front < length + 14 else { return }
            let place = plan.gem.midX + plan.direction * motion.front
            let tone = lit.mix(with: .white, by: 0.55)
            let band = CGRect(x: place - 9, y: plan.capsule.minY, width: 18, height: plan.capsule.height)
            let clear = tone.opacity(0)
            context.fill(
                Path(band),
                with: .linearGradient(
                    Gradient(colors: [clear, tone.opacity(0.85 * (1 - motion.flow)), clear]),
                    startPoint: CGPoint(x: band.minX, y: band.midY), endPoint: CGPoint(x: band.maxX, y: band.midY)))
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
    }

    extension LumenLabChipRenderer {
        func side(_ run: Text.Layout.Run, after: Bool, plan: LumenLabChipPlan?, in context: GraphicsContext) {
            switch (paint.motion.role, after) {
            case (.rest, _), (.arriving, false): context.draw(run)
            case (.leaving, false): return
            case (_, true):
                if let plan { wipe(run, plan: plan, lens: false, in: context) } else { context.draw(run) }
            }
        }

        func name(_ run: Text.Layout.Run, plan: LumenLabChipPlan, in context: GraphicsContext) {
            guard paint.motion.role != .rest else { return context.draw(run) }
            wipe(run, plan: plan, lens: true, in: context)
        }

        private func wipe(_ run: Text.Layout.Run, plan: LumenLabChipPlan, lens: Bool, in context: GraphicsContext) {
            let motion = paint.motion
            let leaving = motion.role == .leaving
            for slice in run {
                let box = slice.typographicBounds.rect
                let place = abs(box.midX - plan.gem.midX)
                let gate = (motion.front - place) / LumenLabChipMotion.soft
                let early = leaving ? 0.5 * min(Double(motion.front) / 35, 1) : 0
                let passed = min(max(gate + early, 0), 1)
                let shown = leaving ? 1 - passed : passed
                guard shown > 0.01 else { continue }
                var copy = context
                copy.opacity = shown
                if shown < 1 { copy.addFilter(.blur(radius: (1 - shown) * 3)) }
                if leaving {
                    copy.translateBy(x: plan.direction * 6 * passed, y: 0)
                } else {
                    let bump = lens ? max(0, 1 - abs(motion.front - place) / 40) * (1 - motion.flow) : 0
                    copy.translateBy(x: box.midX, y: box.midY + 3 * (1 - shown))
                    copy.scaleBy(x: 1 + 0.1 * bump, y: 1 + 0.1 * bump)
                    copy.translateBy(x: -box.midX, y: -box.midY)
                }
                copy.draw(slice)
            }
        }
    }

    struct LumenLabChipSample: Sendable {
        let color: CategoryColor
        let name: String
        let glyph: String
        let amount: String

        static let all = [
            LumenLabChipSample(color: .housing, name: "Housing", glyph: "house", amount: "752,50\u{00A0}€"),
            LumenLabChipSample(
                color: .groceries, name: "Groceries", glyph: "shopping-basket", amount: "310,00\u{00A0}€"),
            LumenLabChipSample(color: .eating, name: "Eating out", glyph: "utensils", amount: "184,20\u{00A0}€"),
        ]

        var chip: SummaryChip {
            SummaryChip(kind: .category(EntityID(), color: OverviewColors.category(color)), name: name, glyph: glyph)
        }

        func sentence(light: CGVector, motion: LumenLabChipMotion, lead: String = "Went to") -> some View {
            LumenLabChipSentence(
                chip: chip, look: .trail, light: light, lead: lead, amount: amount, full: true, gem: .round,
                tuned: true, bead: true, motion: motion)
        }
    }

    struct LumenLabChipCast: View, Animatable {
        var progress: Double
        let from: Int
        let target: Int
        let light: CGVector

        var animatableData: Double {
            get { progress }
            set { progress = newValue }
        }

        var body: some View {
            let samples = LumenLabChipSample.all
            ZStack(alignment: .topLeading) {
                if progress < 1 {
                    samples[from % samples.count].sentence(
                        light: light, motion: LumenLabChipMotion(role: .leaving, ease: progress))
                }
                samples[target % samples.count].sentence(
                    light: light, motion: progress < 1 ? LumenLabChipMotion(role: .arriving, ease: progress) : .rest)
            }
        }
    }

    struct LumenLabChipMotionPage: View {
        let light: CGVector
        @State private var step = 0
        @State private var progress = 1.0
        @State private var held = false

        var body: some View {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(verbatim: "Motion 1. The category changes: a new cast").font(.caption)
                        .foregroundStyle(Lumen.secondaryInk)
                    LumenLabChipCast(progress: progress, from: step, target: step + 1, light: light)
                    HStack(spacing: 12) {
                        Button {
                            play(Motion.settle(Motion.long))
                        } label: {
                            Text(verbatim: "Change the category")
                        }
                        .accessibilityIdentifier("lumenLab.chip.cast")
                        Button {
                            play(Motion.lumen)
                        } label: {
                            Text(verbatim: "Slowly")
                        }
                        .accessibilityIdentifier("lumenLab.chip.slow")
                    }
                    .buttonStyle(.bordered)
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text(verbatim: "Storyboard of the new cast, by its eased progress").font(.caption)
                        .foregroundStyle(Lumen.secondaryInk)
                    ForEach([0, 0.28, 0.43, 0.57, 0.68, 0.8, 0.9, 1], id: \.self) { value in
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

        private func play(_ animation: Animation) {
            if progress >= 1 { step += 1 }
            progress = 0
            withAnimation(animation) { progress = 1 }
        }

        private func flood(_ value: Double) -> some View {
            var motion = LumenLabChipMotion.rest
            motion.flood = value
            return LumenLabChipSample.all[0].sentence(light: light, motion: motion)
        }
    }
#endif
