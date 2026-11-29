#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiCore

    enum LumenLabChipLook: String, CaseIterable, Sendable {
        case pool, crescent, open, slab, share, thread, soft, trail, threads, comb

        var title: String {
            switch self {
            case .pool: "A. Pool in the capsule"
            case .crescent: "B. Pool and crescent"
            case .open: "C. Open pool, no capsule"
            case .slab: "D. Cast light"
            case .share: "E. Track and share"
            case .thread: "F. Gem on a thread"
            case .soft: "H. Soft light"
            case .trail: "J. Glass bead and light trail"
            case .threads: "K. Bead and thread light"
            case .comb: "K. Bead and threads only"
            }
        }
    }

    enum LumenLabChipGem: Sendable {
        case tilted, upright, round, soft
    }

    struct LumenLabChipMetrics: Sendable {
        let unit: CGFloat
        var inset = LumenLabChipPlan.pad
        var tuned = false
    }

    struct LumenLabChipPlan: Sendable {
        static let capHeight: CGFloat = 0.70
        static let pad: CGFloat = 0.26
        static let gemSide: CGFloat = 0.75
        static let corner: CGFloat = 0.32
        static let glyphSide: CGFloat = 0.60
        static let glyphInk: CGFloat = 0.87
        static let glyphDrop: CGFloat = 0.084
        static let glyphFit: CGFloat = 0.47
        static let tilt = -6.0
        static let throwRest: CGFloat = 0.35
        static let throwLean: CGFloat = 2.0
        static let drop: CGFloat = 0.22
        static let reach: CGFloat = 2.6
        static let squash: CGFloat = 0.5
        static let shearLimit: CGFloat = 0.5
        static let slabCorner: CGFloat = 0.2
        static let threadDrop: CGFloat = 0.25

        let capsule: CGRect
        let gem: CGRect
        let direction: CGFloat
        let pool: CGPoint
        let light: CGVector
        let baseline: CGFloat
        let unit: CGFloat
        let tuned: Bool

        var side: CGFloat { gem.width }
        var turn: Angle { .degrees(Self.tilt * direction) }
        var trail: CGFloat { direction > 0 ? capsule.maxX : capsule.minX }
        var shift: CGFloat {
            let shear = min(max(light.dx / max(light.dy, 0.1), -Self.shearLimit), Self.shearLimit)
            return shear * capsule.height / 2
        }

        var slab: Path {
            let start = gem.midX
            let end = trail + direction * 2
            let corners = [
                CGPoint(x: start - shift, y: capsule.minY), CGPoint(x: end - shift, y: capsule.minY),
                CGPoint(x: end + shift, y: capsule.maxY), CGPoint(x: start + shift, y: capsule.maxY),
            ]
            let radius = capsule.height * Self.slabCorner
            var path = Path()
            path.move(to: CGPoint(x: (corners[0].x + corners[1].x) / 2, y: capsule.minY))
            for index in 1...4 {
                path.addArc(tangent1End: corners[index % 4], tangent2End: corners[(index + 1) % 4], radius: radius)
            }
            path.closeSubpath()
            return path
        }

        init(glyph: CGRect, runs: CGRect, baseline: CGFloat, light: CGVector, metrics: LumenLabChipMetrics) {
            let unit = metrics.unit
            let cap = unit * Self.capHeight
            let height = cap + 2 * unit * metrics.inset
            let top = baseline - cap - unit * metrics.inset
            let direction: CGFloat = runs.midX >= glyph.midX ? 1 : -1
            let side = height * Self.gemSide
            let start = direction > 0 ? glyph.minX : glyph.maxX
            let origin = metrics.tuned ? start + direction * height / 2 : glyph.midX
            let lead = origin - direction * height / 2
            let trail = direction > 0 ? runs.maxX : runs.minX
            self.direction = direction
            self.baseline = baseline
            self.unit = unit
            tuned = metrics.tuned
            self.light = CGVector(dx: light.dx * direction, dy: light.dy)
            gem = CGRect(x: origin - side / 2, y: top + (height - side) / 2, width: side, height: side)
            capsule = CGRect(x: min(lead, trail), y: top, width: abs(trail - lead), height: height)
            pool = CGPoint(
                x: origin + direction * side * (Self.throwRest + Self.throwLean * light.dx),
                y: top + height / 2 + height * Self.drop * light.dy)
        }
    }

    struct LumenLabChipPaint {
        let look: LumenLabChipLook
        let dark: Bool
        let body: Color
        let lit: Color?
        let pixel: CGFloat
        var kind = LumenLabChipGem.tilted
        var share = 0.53
        var bead = false
        var motion = LumenLabChipMotion.rest

        var peak: Double { dark ? 0.52 : 0.62 }
        var floor: Double { dark ? 0.14 : 0.2 }

        func ground(_ plan: LumenLabChipPlan, in context: GraphicsContext) {
            let capsule = Path(roundedRect: plan.capsule, cornerRadius: plan.capsule.height / 2, style: .continuous)
            switch look {
            case .slab: return slab(plan, in: context)
            case .share: return track(plan, capsule: capsule, in: context)
            case .thread: return thread(plan, in: context)
            case .soft: return softLight(plan, in: context)
            case .trail, .threads, .comb: return identity(plan, capsule: capsule, in: context)
            case .pool, .crescent, .open: break
            }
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

        private func softLight(_ plan: LumenLabChipPlan, in context: GraphicsContext) {
            let rect = plan.capsule.insetBy(dx: 1.5, dy: 1.5)
            let shape = Path(roundedRect: rect, cornerRadius: rect.height / 2, style: .continuous)
            var soft = context
            soft.addFilter(.blur(radius: plan.capsule.height * 0.09))
            guard let lit else { return soft.fill(shape, with: .style(.fill.tertiary)) }
            let top = min(peak * 1.1, 1)
            let stops: [Gradient.Stop] = [
                .init(color: lit.opacity(top), location: 0),
                .init(color: lit.opacity(top * 0.75), location: 0.5),
                .init(color: lit.opacity(top * 0.45), location: 1),
            ]
            soft.fill(
                shape,
                with: .linearGradient(
                    Gradient(stops: stops), startPoint: CGPoint(x: plan.gem.midX, y: rect.midY),
                    endPoint: CGPoint(x: plan.trail, y: rect.midY)))
        }

        private func slab(_ plan: LumenLabChipPlan, in context: GraphicsContext) {
            var soft = context
            soft.addFilter(.blur(radius: 0.25))
            guard let lit else { return soft.fill(plan.slab, with: .style(.fill.tertiary)) }
            let length = max(abs(plan.trail - plan.gem.midX), 1)
            let stops: [Gradient.Stop] = [
                .init(color: lit.opacity(0), location: 0),
                .init(color: lit.opacity(peak), location: min(plan.side * 0.5 / length, 0.4)),
                .init(color: lit.opacity(peak * 0.5), location: 1),
            ]
            soft.fill(
                plan.slab,
                with: .linearGradient(
                    Gradient(stops: stops), startPoint: CGPoint(x: plan.gem.midX, y: plan.capsule.midY),
                    endPoint: CGPoint(x: plan.trail, y: plan.capsule.midY)))
        }

        private func track(_ plan: LumenLabChipPlan, capsule: Path, in context: GraphicsContext) {
            context.fill(capsule, with: .color(.primary.opacity(dark ? 0.14 : 0.08)))
            guard let lit else { return }
            let rect = plan.capsule
            let width = max(rect.height, rect.width * share)
            let filled = CGRect(
                x: plan.direction > 0 ? rect.minX : rect.maxX - width, y: rect.minY, width: width, height: rect.height)
            context.fill(
                Path(roundedRect: filled, cornerRadius: rect.height / 2, style: .continuous),
                with: .color(lit.opacity(peak)))
        }

        private func thread(_ plan: LumenLabChipPlan, in context: GraphicsContext) {
            let level = plan.baseline + plan.unit * LumenLabChipPlan.threadDrop
            let weight = 1.4 * plan.unit / 19
            let start = CGPoint(x: plan.gem.midX + plan.direction * plan.side * 0.62, y: level)
            let end = CGPoint(x: plan.trail - plan.direction * 3, y: level)
            var line = Path()
            line.move(to: start)
            line.addLine(to: end)
            let head = Path(
                ellipseIn: CGRect(
                    x: end.x - weight * 1.4, y: end.y - weight * 1.4, width: weight * 2.8, height: weight * 2.8))
            let ink = dark ? (lit ?? body) : body
            if dark, lit != nil {
                var glow = context
                glow.blendMode = .plusLighter
                glow.addFilter(.blur(radius: weight * 2.8))
                glow.fill(head, with: .color(ink.opacity(0.9)))
            }
            context.stroke(line, with: .color(ink), style: StrokeStyle(lineWidth: weight, lineCap: .round))
            context.fill(head, with: .color(ink))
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
            if bead { return glass(plan, glyph: glyph, in: context) }
            let grow = kind == .tilted ? 0 : plan.capsule.height * 0.015
            let tile = plan.gem.insetBy(dx: -grow, dy: -grow)
            let center = CGPoint(x: tile.midX, y: tile.midY)
            let shape: Path =
                switch kind {
                case .round, .soft: Path(ellipseIn: tile)
                case .upright: Path(roundedRect: tile, cornerRadius: tile.width * 0.3, style: .continuous)
                case .tilted:
                    Path(roundedRect: tile, cornerRadius: tile.width * LumenLabChipPlan.corner, style: .continuous)
                }
            let turn: Angle = kind == .tilted ? plan.turn : .zero
            var tilted = context
            tilted.translateBy(x: center.x, y: center.y)
            tilted.rotate(by: turn)
            tilted.translateBy(x: -center.x, y: -center.y)
            tilted.fill(shape, with: .color(kind == .soft && !dark ? (lit ?? body) : body))
            let back = -turn.radians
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
            let ink = plan.tuned ? LumenLabChipPlan.glyphFit : LumenLabChipPlan.glyphSide
            let drop = plan.tuned ? -0.027 : LumenLabChipPlan.glyphDrop
            let scale = tile.width * ink / (plan.unit * LumenLabChipPlan.glyphInk)
            tilted.translateBy(x: center.x, y: center.y)
            tilted.scaleBy(x: scale, y: scale)
            tilted.translateBy(x: -box.midX, y: -box.midY - plan.unit * drop)
            tilted.draw(glyph)
        }
    }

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
