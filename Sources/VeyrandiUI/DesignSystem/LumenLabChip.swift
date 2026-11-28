#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiCore

    enum LumenLabChipLook: String, CaseIterable, Sendable {
        case pool, crescent, open

        var title: String {
            switch self {
            case .pool: "A. Pool in the capsule"
            case .crescent: "B. Pool and crescent"
            case .open: "C. Open pool, no capsule"
            }
        }
    }

    struct LumenLabChipPlan: Sendable {
        static let capHeight: CGFloat = 0.70
        static let pad: CGFloat = 0.26
        static let gemSide: CGFloat = 0.75
        static let corner: CGFloat = 0.32
        static let glyphSide: CGFloat = 0.60
        static let glyphInk: CGFloat = 0.87
        static let glyphDrop: CGFloat = 0.084
        static let tilt = -6.0
        static let throwRest: CGFloat = 0.35
        static let throwLean: CGFloat = 2.0
        static let drop: CGFloat = 0.22
        static let reach: CGFloat = 2.6
        static let squash: CGFloat = 0.5

        let capsule: CGRect
        let gem: CGRect
        let direction: CGFloat
        let pool: CGPoint
        let light: CGVector
        let baseline: CGFloat
        let unit: CGFloat

        var side: CGFloat { gem.width }
        var turn: Angle { .degrees(Self.tilt * direction) }

        init(glyph: CGRect, runs: CGRect, baseline: CGFloat, unit: CGFloat, light: CGVector) {
            let cap = unit * Self.capHeight
            let height = cap + 2 * unit * Self.pad
            let top = baseline - cap - unit * Self.pad
            let direction: CGFloat = runs.midX >= glyph.midX ? 1 : -1
            let side = height * Self.gemSide
            let lead = glyph.midX - direction * height / 2
            let trail = direction > 0 ? runs.maxX : runs.minX
            self.direction = direction
            self.baseline = baseline
            self.unit = unit
            self.light = CGVector(dx: light.dx * direction, dy: light.dy)
            gem = CGRect(x: glyph.midX - side / 2, y: top + (height - side) / 2, width: side, height: side)
            capsule = CGRect(x: min(lead, trail), y: top, width: abs(trail - lead), height: height)
            pool = CGPoint(
                x: glyph.midX + direction * side * (Self.throwRest + Self.throwLean * light.dx),
                y: top + height / 2 + height * Self.drop * light.dy)
        }
    }

    struct LumenLabChipPaint {
        let look: LumenLabChipLook
        let dark: Bool
        let body: Color
        let lit: Color?
        let pixel: CGFloat

        private var peak: Double { dark ? 0.52 : 0.62 }
        private var floor: Double { dark ? 0.14 : 0.2 }

        func ground(_ plan: LumenLabChipPlan, in context: GraphicsContext) {
            let capsule = Path(roundedRect: plan.capsule, cornerRadius: plan.capsule.height / 2, style: .continuous)
            guard let lit else {
                if look != .open { context.fill(capsule, with: .style(.fill.tertiary)) }
                return
            }
            let open = look == .open
            var pooled = context
            if !open { pooled.clip(to: capsule) }
            let reach = plan.side * LumenLabChipPlan.reach
            let far = open ? 0 : floor
            let stops: [Gradient.Stop] = [
                .init(color: lit.opacity(peak), location: 0),
                .init(color: lit.opacity(far + (peak - far) * 0.66), location: 0.3),
                .init(color: lit.opacity(far + (peak - far) * 0.22), location: 0.66),
                .init(color: lit.opacity(far), location: 1),
            ]
            pooled.translateBy(x: plan.pool.x, y: plan.pool.y)
            pooled.scaleBy(x: 1, y: LumenLabChipPlan.squash)
            let span = open ? reach : 4000
            pooled.fill(
                Path(ellipseIn: CGRect(x: -span, y: -span, width: 2 * span, height: 2 * span)),
                with: .radialGradient(Gradient(stops: stops), center: .zero, startRadius: 0, endRadius: reach))
            if look == .crescent { crescent(plan, lit: lit, in: context) }
        }

        private func crescent(_ plan: LumenLabChipPlan, lit: Color, in context: GraphicsContext) {
            let rect = plan.capsule
            let width: CGFloat = dark ? 1 : 2.5
            let radius = rect.height / 2 - (dark ? width / 2 : 0)
            var edge = Path()
            let start = plan.direction > 0 ? rect.minX + rect.height / 2 : rect.maxX - rect.height / 2
            edge.move(to: CGPoint(x: start, y: rect.midY + radius))
            if plan.direction < 0 {
                edge.addArc(
                    center: CGPoint(x: rect.minX + rect.height / 2, y: rect.midY), radius: radius,
                    startAngle: .degrees(90), endAngle: .degrees(180), clockwise: false)
            } else {
                edge.addArc(
                    center: CGPoint(x: rect.maxX - rect.height / 2, y: rect.midY), radius: radius,
                    startAngle: .degrees(90), endAngle: .degrees(0), clockwise: true)
            }
            var glow = context
            if dark {
                glow.blendMode = .plusLighter
            } else {
                glow.clip(to: Path(roundedRect: rect, cornerRadius: rect.height / 2, style: .continuous))
                glow.addFilter(.blur(radius: 0.8))
            }
            let stops: [Gradient.Stop] = [
                .init(color: lit.opacity(dark ? 0.85 : 0.8), location: 0),
                .init(color: lit.opacity(dark ? 0.45 : 0.45), location: 0.45),
                .init(color: lit.opacity(0), location: 1),
            ]
            glow.stroke(
                edge,
                with: .radialGradient(
                    Gradient(stops: stops), center: CGPoint(x: plan.pool.x, y: rect.maxY), startRadius: 0,
                    endRadius: plan.side * 3.2),
                style: StrokeStyle(lineWidth: width, lineCap: .round))
        }

        func gem(_ plan: LumenLabChipPlan, glyph: Text.Layout.Run, in context: GraphicsContext) {
            let tile = plan.gem
            let center = CGPoint(x: tile.midX, y: tile.midY)
            let shape = Path(roundedRect: tile, cornerRadius: tile.width * LumenLabChipPlan.corner, style: .continuous)
            var tilted = context
            tilted.translateBy(x: center.x, y: center.y)
            tilted.rotate(by: plan.turn)
            tilted.translateBy(x: -center.x, y: -center.y)
            tilted.fill(shape, with: .color(body))
            let back = -plan.turn.radians
            let ray = CGVector(
                dx: plan.light.dx * cos(back) - plan.light.dy * sin(back),
                dy: plan.light.dx * sin(back) + plan.light.dy * cos(back))
            var rim = tilted
            rim.clip(to: shape)
            rim.stroke(
                shape,
                with: .linearGradient(
                    Gradient(colors: [.white.opacity(dark ? 0.45 : 0.6), .white.opacity(0)]),
                    startPoint: CGPoint(
                        x: center.x - ray.dx * tile.width * 0.62, y: center.y - ray.dy * tile.width * 0.62),
                    endPoint: CGPoint(
                        x: center.x + ray.dx * tile.width * 0.05, y: center.y + ray.dy * tile.width * 0.05)),
                lineWidth: 2 * max(pixel, 0.5))
            let box = glyph.typographicBounds.rect
            let scale = tile.width * LumenLabChipPlan.glyphSide / (plan.unit * LumenLabChipPlan.glyphInk)
            tilted.translateBy(x: center.x, y: center.y)
            tilted.scaleBy(x: scale, y: scale)
            tilted.translateBy(x: -box.midX, y: -box.midY - plan.unit * LumenLabChipPlan.glyphDrop)
            tilted.draw(glyph)
        }
    }

    struct LumenLabChipRenderer: TextRenderer {
        let paint: LumenLabChipPaint
        let light: CGVector
        let unit: CGFloat

        var displayPadding: EdgeInsets { .init(top: 8, leading: 8, bottom: 8, trailing: 8) }

        func draw(layout: Text.Layout, in context: inout GraphicsContext) {
            for line in layout {
                let runs = line.filter { $0[ChipMark.self] != nil }
                guard let glyph = runs.first(where: { $0[ChipGlyphMark.self] != nil }), let first = runs.first else {
                    for run in line { context.draw(run) }
                    continue
                }
                let union = runs.dropFirst().reduce(first.typographicBounds.rect) {
                    $0.union($1.typographicBounds.rect)
                }
                let plan = LumenLabChipPlan(
                    glyph: glyph.typographicBounds.rect, runs: union, baseline: glyph.typographicBounds.origin.y,
                    unit: unit,
                    light: light)
                paint.ground(plan, in: context)
                for run in line where run[ChipGlyphMark.self] == nil { context.draw(run) }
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
        @Environment(\.self) private var environment
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.displayScale) private var displayScale
        @ScaledMetric(relativeTo: .title2) private var unit: CGFloat = 19
        @ScaledMetric(relativeTo: .title2) private var scale: CGFloat = 1

        var body: some View {
            let glyph = Text(Image(decorative: chip.style.glyph, bundle: SummaryChip.glyphBundle))
                .fontWeight(.bold)
                .foregroundStyle(Color("OverviewOnIdentity", bundle: SummaryChip.glyphBundle))
                .customAttribute(ChipGlyphMark())
            let name = Text(verbatim: SummaryChip.capsuleName(chip.name)).foregroundStyle(Color.primary)
            let gap = Text(verbatim: "\u{00A0}").kerning(-1.5 * scale)
            let edge = Text(verbatim: "\u{00A0}").kerning(1.4 * scale)
            let capsule = Text("\(glyph)\(gap)\(name)\(edge)").tracking(0).font(VeyrandiTypography.font(.summaryChip))
                .customAttribute(ChipMark(tone: chip.style.tone))
            let money = Text(verbatim: amount).foregroundStyle(Color.primary).monospacedDigit()
            Text("\(Text(verbatim: lead)) \(capsule) \(money).")
                .tracking(VeyrandiTypography.tracking(.summary, scale: scale))
                .font(VeyrandiTypography.font(.summary))
                .foregroundStyle(Lumen.secondaryInk)
                .lineHeight(.multiple(factor: 1.2))
                .fixedSize(horizontal: false, vertical: true)
                .textRenderer(
                    LumenLabChipRenderer(
                        paint: LumenLabChipPaint(
                            look: look, dark: colorScheme == .dark, body: tile, lit: lit, pixel: 1 / displayScale),
                        light: light, unit: unit))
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

    struct LumenLabChipPage: View {
        let light: CGVector

        private static let lead = "The largest share went to"
        private static let amount = "752,50\u{00A0}€"

        var body: some View {
            VStack(alignment: .leading, spacing: 22) {
                row("Today: the sticker") { today(.sticker) }
                row("Today: the gem prototype") { today(.gem) }
                ForEach(LumenLabChipLook.allCases, id: \.self) { look in
                    row(look.title) { sentence(look, chip(.housing, "Housing", "house"), light) }
                }
                row("B. Tilt to the leading side") {
                    sentence(.crescent, chip(.housing, "Housing", "house"), Self.vector(-1))
                }
                row("B. Tilt to the trailing side") {
                    sentence(.crescent, chip(.housing, "Housing", "house"), Self.vector(1))
                }
                row("B. Other hues") {
                    VStack(alignment: .leading, spacing: 10) {
                        sentence(.crescent, chip(.eating, "Eating out", "utensils"), light)
                        sentence(.crescent, chip(.transport, "Transport", "bus"), light)
                        sentence(.crescent, chip(.groceries, "Groceries", "shopping-basket"), light)
                    }
                }
                row("B. Label tone: an account") {
                    LumenLabChipSentence(
                        chip: SummaryChip(kind: .account, name: "Main card"), look: .crescent, light: light,
                        lead: "Paid from", amount: Self.amount)
                }
                row("B. Right-to-left") {
                    LumenLabChipSentence(
                        chip: chip(.housing, "السكن", "house"), look: .crescent, light: light,
                        lead: "أكبر حصة ذهبت إلى",
                        amount: Self.amount
                    )
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .environment(\.layoutDirection, .rightToLeft)
                }
            }
        }

        static func vector(_ tilt: Double) -> CGVector {
            let turn = (15 + 20 * tilt) * Double.pi / 180
            return CGVector(dx: sin(turn), dy: cos(turn))
        }

        private func chip(_ color: CategoryColor, _ name: String, _ glyph: String) -> SummaryChip {
            SummaryChip(kind: .category(EntityID(), color: OverviewColors.category(color)), name: name, glyph: glyph)
        }

        private func sentence(_ look: LumenLabChipLook, _ chip: SummaryChip, _ light: CGVector) -> some View {
            LumenLabChipSentence(chip: chip, look: look, light: light, lead: Self.lead, amount: Self.amount)
        }

        private func today(_ treatment: SummaryChipTreatment) -> some View {
            SummarySentence(chip: chip(.housing, "Housing", "house"), trailing: "") { chip in
                let money = Text(verbatim: Self.amount).foregroundStyle(.primary).monospacedDigit()
                return Text("\(Text(verbatim: Self.lead)) \(chip) \(money).")
            }
            .environment(\.summaryChipTreatment, treatment)
            .environment(\.lumenLight, light)
        }

        private func row(_ title: String, @ViewBuilder content: () -> some View) -> some View {
            VStack(alignment: .leading, spacing: 8) {
                Text(verbatim: title).font(.caption).foregroundStyle(Lumen.secondaryInk)
                content()
            }
        }
    }
#endif
