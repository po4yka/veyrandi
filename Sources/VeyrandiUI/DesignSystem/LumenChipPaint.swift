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
        case neutral, flat
    }

    let form: Form
    let dark: Bool
    let body: Color
    let lit: Color
    let pixel: CGFloat
    var cast = LumenChipCast.rest

    var fill: Ground { form == .lit ? .neutral : .flat }
    static let flat = (light: 0.2, dark: 0.14)

    private var flatMix: Double { dark ? Self.flat.dark : Self.flat.light }

    func ground(_ plan: LumenChipPlan, in context: GraphicsContext) {
        let capsule = Path(roundedRect: plan.capsule, cornerRadius: plan.capsule.height / 2, style: .continuous)
        guard fill == .neutral else { return flat(capsule, in: context) }
        var faded = context
        faded.opacity = cast.plain
        faded.fill(capsule, with: .style(.fill))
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
        let drop = glyph[ChipGlyphMark.self]?.drop ?? LumenChipPlan.glyphDrop
        let scale = plan.glyphScale
        var placed = context
        placed.translateBy(
            x: plan.center.x + plan.side * 0.46 * CGFloat(sin(angle)) * plan.direction, y: plan.center.y)
        placed.scaleBy(x: scale * max(CGFloat(cos(angle)), 0.02), y: scale)
        placed.translateBy(x: -box.midX, y: -box.midY + plan.unit * drop)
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
