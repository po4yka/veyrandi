#if os(iOS) && DEBUG
    import SwiftUI

    struct LumenLabChipBead {
        let tile: CGRect
        let light: CGVector
        let direction: CGFloat
        let dark: Bool

        var center: CGPoint { CGPoint(x: tile.midX, y: tile.midY) }
        var side: CGFloat { tile.width }
        var shape: Path { Path(ellipseIn: tile) }
        var parallax: CGFloat { -(light.dx - 0.26 * direction) * side * 0.1 }

        private func point(_ distance: CGFloat) -> CGPoint {
            CGPoint(x: center.x + light.dx * side * distance, y: center.y + light.dy * side * distance)
        }

        func body(_ color: Color) -> GraphicsContext.Shading {
            let stops: [Gradient.Stop] = [
                .init(color: color.mix(with: .white, by: dark ? 0.2 : 0.16), location: 0),
                .init(color: color, location: 0.55),
                .init(color: color.mix(with: .black, by: dark ? 0.12 : 0.26), location: 1),
            ]
            return .radialGradient(Gradient(stops: stops), center: point(-0.18), startRadius: 0, endRadius: side * 0.66)
        }

        func lune(_ angle: Double) -> Path {
            let radius = side / 2
            let width = CGFloat(cos(angle))
            var path = Path()
            let steps = 24
            for step in 0...steps {
                let turn = -Double.pi / 2 + Double.pi * Double(step) / Double(steps)
                let spot = CGPoint(
                    x: center.x - direction * radius * CGFloat(cos(turn)), y: center.y + radius * CGFloat(sin(turn)))
                if step == 0 { path.move(to: spot) } else { path.addLine(to: spot) }
            }
            for step in 0...steps {
                let turn = Double.pi / 2 - Double.pi * Double(step) / Double(steps)
                path.addLine(
                    to: CGPoint(
                        x: center.x - direction * radius * width * CGFloat(cos(turn)),
                        y: center.y + radius * CGFloat(sin(turn))))
            }
            path.closeSubpath()
            return path
        }

        func caustic(_ color: Color, strength: Double, in context: GraphicsContext) {
            let tone = dark ? Color.white.mix(with: color, by: 0.35) : color
            context.fill(
                shape,
                with: .radialGradient(
                    Gradient(colors: [tone.opacity(0.9 * strength), tone.opacity(0)]), center: point(0.4),
                    startRadius: 0, endRadius: side * 0.52))
            let arc = Path(ellipseIn: tile.insetBy(dx: 0.9, dy: 0.9))
            let bright = tone.mix(with: .white, by: 0.6)
            context.stroke(
                arc,
                with: .radialGradient(
                    Gradient(colors: [bright.opacity(0.95 * strength), bright.opacity(0)]), center: point(0.5),
                    startRadius: 0, endRadius: side * 0.6),
                lineWidth: 1.3)
        }

        func fringe(strength: Double, in context: GraphicsContext) {
            var spectrum = context
            if dark { spectrum.blendMode = .plusLighter }
            let warm = Color.orange
            let cool = Color.cyan
            for (tone, inset) in [(warm, 0.35), (cool, 1.9)] {
                spectrum.stroke(
                    Path(ellipseIn: tile.insetBy(dx: inset, dy: inset)),
                    with: .radialGradient(
                        Gradient(colors: [tone.opacity(0.7 * strength), tone.opacity(0)]), center: point(0.5),
                        startRadius: 0, endRadius: side * 0.46),
                    lineWidth: 0.8)
            }
        }

        func specular(in context: GraphicsContext) {
            let facing = atan2(-light.dy, -light.dx)
            var arc = Path()
            arc.addArc(
                center: center, radius: side * 0.37, startAngle: .radians(facing - 0.6),
                endAngle: .radians(facing + 0.6), clockwise: false)
            var gloss = context
            gloss.addFilter(.blur(radius: side * 0.022))
            gloss.stroke(
                arc, with: .color(.white.opacity(dark ? 0.5 : 0.62)),
                style: StrokeStyle(lineWidth: side * 0.085, lineCap: .round))
        }

        func rim(pixel: CGFloat, in context: GraphicsContext) {
            context.stroke(
                shape,
                with: .linearGradient(
                    Gradient(colors: [.white.opacity(dark ? 0.55 : 0.7), .white.opacity(0)]), startPoint: point(-0.56),
                    endPoint: point(0.05)),
                lineWidth: 2 * max(pixel, 0.5))
        }
    }

    extension LumenLabChipPaint {
        func glass(_ plan: LumenLabChipPlan, glyph: Text.Layout.Run, in context: GraphicsContext) {
            let grow = plan.capsule.height * 0.015
            let bead = LumenLabChipBead(
                tile: plan.gem.insetBy(dx: -grow, dy: -grow), light: plan.light, direction: plan.direction, dark: dark)
            let angle = motion.role == .rest ? Double.pi : Double.pi * motion.turn
            var inner = context
            inner.clip(to: bead.shape)
            if motion.role == .leaving {
                inner.fill(bead.shape, with: bead.body(body))
                if angle < .pi / 2 { symbol(glyph, plan: plan, bead: bead, angle: angle, in: inner) }
                bead.caustic(lit ?? body, strength: 1 - motion.flow, in: inner)
                if lit != nil { bead.fringe(strength: 1 - motion.flow, in: inner) }
                return
            }
            inner.fill(bead.lune(angle), with: bead.body(body))
            if angle > .pi / 2 { symbol(glyph, plan: plan, bead: bead, angle: angle - .pi, in: inner) }
            let strength = motion.role == .rest ? 1 : motion.flow
            bead.caustic(lit ?? body, strength: strength, in: inner)
            if lit != nil { bead.fringe(strength: strength, in: inner) }
            bead.specular(in: inner)
            bead.rim(pixel: pixel, in: inner)
        }

        private func symbol(
            _ glyph: Text.Layout.Run, plan: LumenLabChipPlan, bead: LumenLabChipBead, angle: Double,
            in context: GraphicsContext
        ) {
            let box = glyph.typographicBounds.rect
            let scale = bead.side * LumenLabChipPlan.glyphFit / (plan.unit * LumenLabChipPlan.glyphInk)
            let shift = bead.side * 0.46 * CGFloat(sin(angle)) * plan.direction + bead.parallax
            var placed = context
            placed.translateBy(x: bead.center.x + shift, y: bead.center.y)
            placed.scaleBy(x: scale * max(CGFloat(cos(angle)), 0.02), y: scale)
            placed.translateBy(x: -box.midX, y: -box.midY + plan.unit * 0.027)
            var depth = placed
            depth.opacity = dark ? 0.3 : 0.28
            depth.addFilter(.colorMultiply(dark ? .white : .black))
            depth.translateBy(x: plan.light.dx * 0.9 / scale, y: plan.light.dy * 0.9 / scale)
            depth.draw(glyph)
            placed.draw(glyph)
        }
    }
#endif
