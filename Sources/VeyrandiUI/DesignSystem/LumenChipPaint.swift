import SwiftUI
import VeyrandiPresentation

struct LumenChipPaint {
    enum Form: Sendable {
        case lit, flat, outlined

        static func select(increasedContrast: Bool, reduceTransparency: Bool) -> Form {
            if increasedContrast { return .outlined }
            return reduceTransparency ? .flat : .lit
        }
    }

    enum Ground: Sendable {
        case trail, neutral, flat
    }

    let form: Form
    let dark: Bool
    let body: Color
    let lit: Color
    let neutral: Bool
    let pixel: CGFloat
    var cast = LumenChipCast.rest

    var fill: Ground { form != .lit ? .flat : neutral ? .neutral : .trail }
    var open: Bool { fill == .trail }
    static let trail = (light: 0.71, dark: 0.44)
    static let flat = (light: 0.2, dark: 0.14)

    private var trailPeak: Double { dark ? Self.trail.dark : Self.trail.light }
    private var flatMix: Double { dark ? Self.flat.dark : Self.flat.light }

    func ground(_ plan: LumenChipPlan, span: CGFloat, in context: GraphicsContext) {
        let capsule = Path(roundedRect: plan.capsule, cornerRadius: plan.capsule.height / 2, style: .continuous)
        switch fill {
        case .flat: return flat(capsule, in: context)
        case .neutral:
            var faded = context
            faded.opacity = cast.plain
            return faded.fill(capsule, with: .style(.fill.tertiary))
        case .trail: break
        }
        var clipped = context
        clipped.clip(to: capsule)
        if cast.role == .arriving { clipped.clip(to: Path(ellipseIn: plan.bead), options: .inverse) }
        let front = cast.front(span: span)
        let reach = cast.role == .arriving ? min(max(front / plan.length, 0.02), 1) : 1
        let stops = (0...16).map { step -> Gradient.Stop in
            let place = Double(step) / 16
            let level = level(place, reach: reach, length: plan.length, front: front)
            return .init(color: lit.opacity(trailPeak * level), location: place)
        }
        clipped.fill(
            capsule,
            with: .linearGradient(
                Gradient(stops: stops), startPoint: CGPoint(x: plan.bead.midX, y: plan.capsule.midY),
                endPoint: CGPoint(x: plan.trail, y: plan.capsule.midY)))
        if cast.role == .arriving, !cast.calm { crest(plan, lit: lit, front: front, in: clipped) }
    }

    private func flat(_ capsule: Path, in context: GraphicsContext) {
        var faded = context
        faded.opacity = cast.plain
        faded.fill(capsule, with: .color(Lumen.card.mix(with: lit, by: flatMix, in: .device)))
        guard form == .outlined else { return }
        var inner = faded
        inner.clip(to: capsule)
        inner.stroke(capsule, with: .color(body), lineWidth: 2)
    }

    private func level(_ place: Double, reach: Double, length: CGFloat, front: CGFloat) -> Double {
        let inside = place / reach
        let rest = inside < 0.5 ? 1 - 0.58 * inside / 0.5 : 0.42 * max(0, 1 - (inside - 0.5) / 0.5)
        switch cast.role {
        case .rest: return rest
        case .arriving: return place <= reach ? rest * min(Double(front) / 24, 1) : 0
        case .leaving:
            let gate = Double((CGFloat(place) * length - front) / LumenChipCast.soft)
            return rest * min(max(gate, 0), 1)
        }
    }

    private func crest(_ plan: LumenChipPlan, lit: Color, front: CGFloat, in context: GraphicsContext) {
        guard front < plan.length + 14 else { return }
        let place = plan.bead.midX + plan.direction * front
        let tone = lit.mix(with: .white, by: 0.55)
        let band = CGRect(x: place - 9, y: plan.capsule.minY, width: 18, height: plan.capsule.height)
        let clear = tone.opacity(0)
        context.fill(
            Path(band),
            with: .linearGradient(
                Gradient(colors: [clear, tone.opacity((dark ? 0.3 : 0.85) * (1 - cast.flow)), clear]),
                startPoint: CGPoint(x: band.minX, y: band.midY), endPoint: CGPoint(x: band.maxX, y: band.midY)))
    }
}

extension LumenChipPaint {
    func bead(_ plan: LumenChipPlan, glyph: Text.Layout.Run, in context: GraphicsContext) {
        let shape = Path(ellipseIn: plan.bead)
        let angle = cast.role == .rest ? Double.pi : Double.pi * cast.turn
        var inner = context
        inner.clip(to: shape)
        if cast.role == .leaving {
            inner.opacity = min(1, (1 - cast.turn) / 0.4)
            inner.fill(shape, with: .color(body))
            if angle < .pi / 2 { symbol(glyph, plan: plan, angle: angle, in: inner) }
            return
        }
        inner.fill(cast.role == .rest ? shape : lune(plan, angle: angle), with: .color(body))
        if angle > .pi / 2 { symbol(glyph, plan: plan, angle: angle - .pi, in: inner) }
        guard form == .lit else { return }
        let lit = CGPoint(
            x: plan.center.x - plan.light.dx * plan.side * 0.56, y: plan.center.y - plan.light.dy * plan.side * 0.56)
        let far = CGPoint(
            x: plan.center.x + plan.light.dx * plan.side * 0.05, y: plan.center.y + plan.light.dy * plan.side * 0.05)
        inner.stroke(
            shape,
            with: .linearGradient(
                Gradient(colors: [.white.opacity(dark ? 0.45 : 0.6), .white.opacity(0)]), startPoint: lit,
                endPoint: far),
            lineWidth: 2 * max(pixel, 0.5))
    }

    private func symbol(_ glyph: Text.Layout.Run, plan: LumenChipPlan, angle: Double, in context: GraphicsContext) {
        let box = glyph.typographicBounds.rect
        let scale = plan.glyphScale
        var placed = context
        placed.translateBy(
            x: plan.center.x + plan.side * 0.46 * CGFloat(sin(angle)) * plan.direction, y: plan.center.y)
        placed.scaleBy(x: scale * max(CGFloat(cos(angle)), 0.02), y: scale)
        placed.translateBy(x: -box.midX, y: -box.midY + plan.unit * LumenChipPlan.glyphDrop)
        placed.draw(glyph)
    }

    private func lune(_ plan: LumenChipPlan, angle: Double) -> Path {
        let radius = plan.side / 2
        let width = CGFloat(cos(angle))
        var path = Path()
        let steps = 24
        for step in 0...steps {
            let turn = -Double.pi / 2 + Double.pi * Double(step) / Double(steps)
            let spot = CGPoint(
                x: plan.center.x - plan.direction * radius * CGFloat(cos(turn)),
                y: plan.center.y + radius * CGFloat(sin(turn)))
            if step == 0 { path.move(to: spot) } else { path.addLine(to: spot) }
        }
        for step in 0...steps {
            let turn = Double.pi / 2 - Double.pi * Double(step) / Double(steps)
            path.addLine(
                to: CGPoint(
                    x: plan.center.x - plan.direction * radius * width * CGFloat(cos(turn)),
                    y: plan.center.y + radius * CGFloat(sin(turn))))
        }
        path.closeSubpath()
        return path
    }
}
