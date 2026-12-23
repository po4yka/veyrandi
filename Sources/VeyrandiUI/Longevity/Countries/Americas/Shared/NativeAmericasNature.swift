#if os(iOS)
    import SwiftUI

    extension NativeCountryInk {
        var americasLeafShade: Color { leaf.mix(with: deep, by: 0.38) }
        var americasLeafLight: Color { leaf.mix(with: pale, by: 0.24) }
        var americasSand: Color { roof.mix(with: pale, by: 0.42) }
        var americasSandShade: Color { roof.mix(with: ridge, by: 0.42) }
        var americasWood: Color { accent.mix(with: ridge, by: 0.5) }
    }

    extension GraphicsContext {
        func americasFoliage(
            _ light: Color, _ shade: Color, _ lobes: [(Double, Double, Double)], floor: Double? = nil
        ) {
            var outline = Path()
            for (center, top, width) in lobes {
                outline.addEllipse(in: CGRect(x: center - width / 2, y: top, width: width, height: width * 0.84))
                if let floor, floor > top + width * 0.42 {
                    outline.addRect(
                        CGRect(
                            x: center - width / 2, y: top + width * 0.42, width: width,
                            height: floor - top - width * 0.42))
                }
            }
            fill(outline, with: .color(shade))
            var local = self
            local.clip(to: outline)
            for (center, top, width) in lobes {
                local.fill(
                    Path(
                        ellipseIn: CGRect(
                            x: center - width * 0.6, y: top - width * 0.1, width: width * 0.86, height: width * 0.7)),
                    with: .color(light))
            }
        }

        func americasBush(_ ink: NativeCountryInk, _ center: Double, base: Double, width: Double) {
            americasFoliage(
                ink.leaf, ink.americasLeafShade,
                [
                    (center - width * 0.28, base - width * 0.4, width * 0.46),
                    (center + width * 0.28, base - width * 0.42, width * 0.46),
                    (center, base - width * 0.58, width * 0.56),
                ], floor: base)
        }

        func americasTree(_ ink: NativeCountryInk, _ center: Double, base: Double, height: Double) {
            let crown = base - height
            americasLine(ink.ridge, height * 0.075, [(center, base), (center, base - height * 0.6)])
            americasLine(
                ink.ridge, height * 0.045,
                [
                    (center - height * 0.17, base - height * 0.58), (center, base - height * 0.36),
                    (center + height * 0.18, base - height * 0.62),
                ])
            americasFoliage(
                ink.leaf, ink.americasLeafShade,
                [
                    (center - height * 0.2, crown + height * 0.26, height * 0.38),
                    (center + height * 0.21, crown + height * 0.28, height * 0.36),
                    (center, crown, height * 0.44), (center + height * 0.02, crown + height * 0.3, height * 0.34),
                ])
        }

        func americasCypress(
            _ ink: NativeCountryInk, _ center: Double, base: Double, height: Double, width: Double
        ) {
            let half = width / 2, crown = base - height
            americasBox(ink.ridge, center - 0.8, base - 3, 1.6, 3)
            americasSmooth(
                ink.americasLeafShade,
                [
                    (center, crown), (center + half * 0.7, crown + height * 0.34),
                    (center + half, base - height * 0.28),
                    (center + half * 0.6, base - 2), (center - half * 0.6, base - 2),
                    (center - half, base - height * 0.28),
                    (center - half * 0.7, crown + height * 0.34), (center, crown),
                ])
            americasSmooth(
                ink.leaf,
                [
                    (center - half * 0.1, crown + height * 0.08), (center + half * 0.16, base - height * 0.36),
                    (center - half * 0.2, base - height * 0.1), (center - half * 0.78, base - height * 0.24),
                    (center - half * 0.62, crown + height * 0.4), (center - half * 0.1, crown + height * 0.08),
                ])
        }

        func americasConifer(_ ink: NativeCountryInk, _ center: Double, base: Double, height: Double) {
            americasBox(ink.ridge, center - height * 0.03, base - height * 0.12, height * 0.06, height * 0.12)
            for (top, floor, width) in [(0.46, 0.08, 0.5), (0.7, 0.32, 0.4), (0.88, 0.54, 0.3), (1.0, 0.74, 0.2)] {
                let peak = base - height * top, foot = base - height * floor, half = height * width / 2
                americasShape(
                    ink.americasLeafShade,
                    [
                        (center, peak), (center + half, foot), (center + half * 0.4, foot - height * 0.03),
                        (center, foot + height * 0.02), (center - half * 0.4, foot - height * 0.03),
                        (center - half, foot),
                    ])
                americasShape(
                    ink.leaf,
                    [
                        (center, peak), (center + half * 0.1, foot - height * 0.04),
                        (center - half * 0.4, foot - height * 0.03),
                        (center - half, foot),
                    ])
            }
        }

        func americasPalm(_ ink: NativeCountryInk, _ foot: CGPoint, height: Double, lean: Double) {
            let crown = (foot.x + lean, foot.y - height), reach = max(height * 0.36, 8)
            let bend: NativeAmericasPoints = [(foot.x, foot.y), (foot.x, foot.y - height * 0.55), crown]
            americasBend(ink.ridge, 2, bend)
            americasBend(ink.stone, 0.8, bend.map { ($0.0 - 0.5, $0.1) })
            for (side, drop, lift) in [(-0.62, 0.66, 0.24), (0.62, 0.68, 0.24), (0.1, 0.74, 0.1)] {
                americasFrond(ink.americasLeafShade, crown, (side * reach, drop * reach, lift * reach))
            }
            for (side, drop, lift) in [
                (-1.0, 0.3, 0.52), (1.0, 0.32, 0.52), (-0.84, -0.26, 0.42), (0.84, -0.24, 0.42),
                (-0.44, -0.62, 0.2), (0.46, -0.6, 0.2),
            ] {
                americasFrond(ink.leaf, crown, (side * reach, drop * reach, lift * reach))
            }
        }

        func americasFrond(
            _ color: Color, _ crown: (Double, Double), _ tip: (Double, Double, Double), thickness: Double = 0.34
        ) {
            let end = CGPoint(x: crown.0 + tip.0, y: crown.1 + tip.1)
            let middle = CGPoint(x: crown.0 + tip.0 * 0.5, y: crown.1 + tip.1 * 0.5 - tip.2)
            let drop = max(abs(tip.0) * thickness, 2.2)
            var frond = Path()
            frond.move(to: CGPoint(x: crown.0, y: crown.1))
            frond.addQuadCurve(to: end, control: middle)
            frond.addQuadCurve(
                to: CGPoint(x: crown.0, y: crown.1), control: CGPoint(x: middle.x - tip.1 * 0.12, y: middle.y + drop))
            fill(frond, with: .color(color))
        }

        func americasCloud(_ color: Color, _ left: Double, base: Double, width: Double) {
            var cloud = Capsule().path(
                in: CGRect(x: left, y: base - width * 0.16, width: width, height: width * 0.16))
            for (offset, size) in [(0.2, 0.24), (0.36, 0.38), (0.6, 0.3)] {
                cloud.addEllipse(
                    in: CGRect(
                        x: left + width * offset, y: base - width * (size * 0.72 + 0.06), width: width * size,
                        height: width * size * 0.8))
            }
            fill(cloud, with: .color(color))
        }

        func americasStones(_ ink: NativeCountryInk, _ stones: [(Double, Double, Double)]) {
            for (left, base, width) in stones {
                let height = width * 0.52
                americasShape(
                    ink.ridge,
                    [
                        (left, base), (left + width * 0.1, base - height * 0.7), (left + width * 0.42, base - height),
                        (left + width * 0.82, base - height * 0.74), (left + width, base),
                    ])
                americasShape(
                    ink.slope,
                    [
                        (left + width * 0.1, base - height * 0.7), (left + width * 0.42, base - height),
                        (left + width * 0.82, base - height * 0.74), (left + width * 0.46, base - height * 0.5),
                    ])
            }
        }

        func americasGrass(_ color: Color, _ tufts: [(Double, Double, Double)]) {
            for (center, base, height) in tufts {
                for (lean, size) in [(-0.62, 0.66), (-0.24, 0.96), (0.16, 1.0), (0.58, 0.7)] {
                    let root = center + lean * height * 0.3
                    americasShape(
                        color,
                        [
                            (root - height * 0.09, base), (center + lean * height, base - height * size),
                            (root + height * 0.09, base),
                        ])
                }
            }
        }
    }
#endif
