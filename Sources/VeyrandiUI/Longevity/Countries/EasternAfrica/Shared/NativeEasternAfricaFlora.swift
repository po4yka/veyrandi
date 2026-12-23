#if os(iOS)
    import SwiftUI

    extension GraphicsContext {
        func easternAfricaCrown(_ lobes: [(Double, Double, Double)], _ ink: NativeCountryInk) {
            var shade = Path(), light = Path()
            for (left, top, radius) in lobes {
                shade.addEllipse(in: CGRect(x: left - radius, y: top - radius, width: radius * 2, height: radius * 2))
                let part = radius * 0.72
                light.addEllipse(
                    in: CGRect(
                        x: left - radius * 0.2 - part, y: top - radius * 0.22 - part, width: part * 2, height: part * 2)
                )
            }
            fill(shade, with: .color(ink.easternAfricaBush))
            fill(light, with: .color(ink.leaf))
        }

        func easternAfricaUmbrella(_ center: Double, _ top: Double, width: Double, _ ink: NativeCountryInk) {
            let half = width / 2, deep = width * 0.17
            let outline = Path.easternAfricaCurve([
                (center - half, top + deep), (center - half * 0.72, top + deep * 0.42), (center - half * 0.2, top),
                (center + half * 0.4, top + deep * 0.1), (center + half * 0.84, top + deep * 0.5),
                (center + half, top + deep * 1.05), (center + half * 0.5, top + deep * 1.24),
                (center, top + deep * 1.08), (center - half * 0.5, top + deep * 1.28),
            ])
            fill(outline, with: .color(ink.easternAfricaBush))
            fill(
                .easternAfricaCurve([
                    (center - half * 0.94, top + deep * 0.88), (center - half * 0.66, top + deep * 0.36),
                    (center - half * 0.2, top), (center + half * 0.4, top + deep * 0.1),
                    (center + half * 0.76, top + deep * 0.46), (center + half * 0.3, top + deep * 0.72),
                    (center - half * 0.3, top + deep * 0.66),
                ]), with: .color(ink.leaf))
        }

        func easternAfricaCloud(_ left: Double, _ base: Double, width: Double, _ color: Color) {
            fill(
                .easternAfricaCurve([
                    (left, base), (left + width * 0.1, base - width * 0.07), (left + width * 0.24, base - width * 0.09),
                    (left + width * 0.36, base - width * 0.18), (left + width * 0.54, base - width * 0.19),
                    (left + width * 0.66, base - width * 0.11), (left + width * 0.84, base - width * 0.1),
                    (left + width, base), (left + width * 0.5, base + width * 0.012),
                ]), with: .color(color))
        }

        func easternAfricaMist(_ left: Double, _ middle: Double, width: Double, _ color: Color) {
            fill(
                .easternAfricaCurve([
                    (left, middle), (left + width * 0.2, middle - width * 0.045), (left + width * 0.5, middle - 2.6),
                    (left + width * 0.76, middle - width * 0.04), (left + width, middle),
                    (left + width * 0.7, middle + 2.2), (left + width * 0.3, middle + 1.8),
                ]), with: .color(color))
        }

        func easternAfricaPlume(_ puffs: [(Double, Double, Double)], _ color: Color) {
            for (index, puff) in puffs.enumerated() {
                disc(CGPoint(x: puff.0, y: puff.1), puff.2, color)
                guard index > 0 else { continue }
                let last = puffs[index - 1], run = puff.0 - last.0, rise = puff.1 - last.1
                let span = max(hypot(run, rise), 0.1) / 0.76, side = (-rise / span, run / span)
                fill(
                    .polygon([
                        (last.0 + side.0 * last.2, last.1 + side.1 * last.2),
                        (puff.0 + side.0 * puff.2, puff.1 + side.1 * puff.2),
                        (puff.0 - side.0 * puff.2, puff.1 - side.1 * puff.2),
                        (last.0 - side.0 * last.2, last.1 - side.1 * last.2),
                    ]), with: .color(color))
            }
        }

        func easternAfricaGrass(_ center: Double, base: Double, height: Double, _ color: Color) {
            var tuft = Path()
            for (root, lean, share) in [(-2.4, -2.6, 0.62), (-1.2, -1.2, 0.86), (0.0, 0.4, 1.0), (1.2, 1.8, 0.8)] {
                tuft.addPath(
                    .polygon([
                        (center + root - 0.7, base), (center + root + 0.9, base),
                        (center + root + lean, base - height * share),
                    ]))
            }
            fill(tuft, with: .color(color))
        }

        func easternAfricaPapyrus(_ center: Double, base: Double, height: Double, _ ink: NativeCountryInk) {
            for (lean, share) in [(-0.34, 0.72), (-0.14, 0.95), (0.1, 1.0), (0.3, 0.8)] {
                let tip = CGPoint(x: center + lean * height, y: base - share * height)
                easternAfricaLine(
                    [(center + lean * 5, base), (tip.x, tip.y)], 1, ink.leaf.mix(with: ink.pale, by: 0.3))
                var plume = Path()
                for ray in 0..<9 {
                    let angle = Double.pi * (1.06 + 0.11 * Double(ray))
                    plume.addPath(
                        .polygon([
                            (tip.x - 0.5, tip.y + 0.6), (tip.x + 0.5, tip.y + 0.6),
                            (tip.x + cos(angle) * 4.4 + 0.5, tip.y + sin(angle) * 4.4),
                            (tip.x + cos(angle) * 4.4 - 0.5, tip.y + sin(angle) * 4.4),
                        ]))
                }
                fill(plume, with: .color(ink.leaf.mix(with: ink.pale, by: 0.4)))
            }
        }

        func easternAfricaBanana(_ center: Double, base: Double, height: Double, _ ink: NativeCountryInk) {
            let crown = CGPoint(x: center, y: base - height * 0.46)
            fill(
                .polygon([(center - 1.5, base), (center + 1.5, base), (center + 0.8, crown.y), (center - 0.8, crown.y)]
                ),
                with: .color(ink.easternAfricaBush))
            for (index, blade) in [
                (-0.52, -0.02), (0.52, -0.02), (-0.46, 0.26), (0.46, 0.26), (-0.24, 0.46), (0.24, 0.46), (0.02, 0.54),
            ].enumerated() {
                let tip = CGPoint(x: center + blade.0 * height, y: crown.y - blade.1 * height)
                let middle = CGPoint(x: center + blade.0 * height * 0.42, y: crown.y - (blade.1 + 0.2) * height)
                var leaf = Path()
                leaf.move(to: crown)
                leaf.addQuadCurve(to: tip, control: CGPoint(x: middle.x - 1.4, y: middle.y - 1.6))
                leaf.addQuadCurve(to: crown, control: CGPoint(x: middle.x + 1.8, y: middle.y + 3))
                fill(leaf, with: .color(index.isMultiple(of: 2) ? ink.leaf : ink.easternAfricaBush))
            }
        }
    }
#endif
