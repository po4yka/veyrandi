#if os(iOS)
    import SwiftUI

    struct NativeMiddleEastFrond {
        let crown: SIMD2<Double>
        let tip: SIMD2<Double>
        let rise: Double
        let depth: Double

        private func spot(_ part: Double) -> SIMD2<Double> {
            let bend = (crown + tip) / 2 - SIMD2(0, rise * 2)
            let first = crown + (bend - crown) * part, second = bend + (tip - bend) * part
            return first + (second - first) * part
        }

        private func hang(_ part: Double) -> SIMD2<Double> {
            let run = spot(min(part + 0.04, 1)) - spot(max(part - 0.04, 0)), size = max(hypot(run.x, run.y), 0.001)
            let side = SIMD2(-run.y, run.x) / size
            return side.y < 0 ? -side : side
        }

        var path: Path {
            var points = (0...8).map { spot(Double($0) / 8) }
            for tooth in stride(from: 6, through: 1, by: -1) {
                let part = Double(tooth) / 7
                points.append(spot(part + 0.05) + hang(part) * depth * (0.45 + 0.55 * sin(part * .pi)))
                points.append(spot(part - 0.03) + hang(part) * depth * 0.3)
            }
            return .polygon(points.map { ($0.x, $0.y) })
        }
    }

    extension GraphicsContext {
        func middleEastCrown(_ crown: SIMD2<Double>, reach: Double, droop: Double, _ tone: NativeMiddleEastTone) {
            for (color, set) in [
                (tone.shade, [(-0.72, 0.5), (0.72, 0.5), (-0.98, 0.12), (0.98, 0.12), (-0.7, -0.6), (0.7, -0.58)]),
                (tone.base, [(-0.44, 0.72), (0.44, 0.72), (-0.9, -0.3), (0.9, -0.3), (-0.3, -0.72), (0.36, -0.7)]),
            ] {
                for (side, lift) in set {
                    let tip = crown + SIMD2(side, lift + abs(side) * droop) * reach
                    let frond = NativeMiddleEastFrond(
                        crown: crown, tip: tip, rise: reach * 0.2 * abs(side), depth: reach * 0.24)
                    fill(frond.path, with: .color(color))
                }
            }
        }

        func middleEastTrunk(_ base: SIMD2<Double>, _ crown: SIMD2<Double>, width: Double, _ ink: NativeCountryInk) {
            let bark = ink.ridge.mix(with: ink.roof, by: 0.35), bend = SIMD2(base.x, (base.y + crown.y) / 2)
            let trunk = Path { path in
                path.move(to: CGPoint(x: base.x - width * 0.72, y: base.y))
                path.addQuadCurve(
                    to: CGPoint(x: crown.x - width * 0.4, y: crown.y),
                    control: CGPoint(x: bend.x - width * 0.45, y: bend.y))
                path.addLine(to: CGPoint(x: crown.x + width * 0.4, y: crown.y))
                path.addQuadCurve(
                    to: CGPoint(x: base.x + width * 0.72, y: base.y),
                    control: CGPoint(x: bend.x + width * 0.45, y: bend.y))
            }
            middleEastInside(trunk, bark) { inner in
                for ring in stride(from: base.y - 3, to: crown.y, by: -3.4) {
                    inner.middleEastLine(ink.deep, 0.8, [(base.x - 4, ring - 1), (max(base.x, crown.x) + 4, ring + 1)])
                }
            }
        }

        func middleEastDatePalm(_ base: SIMD2<Double>, height: Double, lean: Double = 0, _ ink: NativeCountryInk) {
            let crown = base + SIMD2(lean, -height), reach = max(height * 0.36, 9), tone = ink.middleEastGreen
            middleEastTrunk(base, crown, width: max(height * 0.07, 2.2), ink)
            middleEastCrown(crown, reach: reach, droop: 0.12, tone)
            for side in [-1.0, 1.0] {
                middleEastMold([
                    (
                        ink.accent,
                        [
                            (crown.x + side * 0.6, crown.y + 0.6), (crown.x + side * 3.2, crown.y + 3),
                            (crown.x + side * 3, crown.y + 6.4), (crown.x + side * 1.4, crown.y + 5),
                        ]
                    )
                ])
            }
        }

        func middleEastCoconutPalm(_ base: SIMD2<Double>, height: Double, lean: Double, _ ink: NativeCountryInk) {
            let crown = base + SIMD2(lean, -height), reach = max(height * 0.4, 11)
            middleEastTrunk(base, crown, width: max(height * 0.05, 1.8), ink)
            middleEastCrown(crown, reach: reach, droop: 0.34, ink.middleEastGreen)
            for spot in [SIMD2(-2.2, 1.4), SIMD2(2.1, 1.8), SIMD2(0.2, 3.2)] {
                disc(CGPoint(x: crown.x + spot.x, y: crown.y + spot.y), 1.25, ink.middleEastClay.dark)
            }
        }

        func middleEastClump(_ base: SIMD2<Double>, width: Double, height: Double, _ tone: NativeMiddleEastTone) {
            for (color, lobes) in [
                (tone.shade, [(0.0, 0.42, 0.34), (-0.3, 0.3, 0.28), (0.32, 0.3, 0.26), (0.1, 0.68, 0.3)]),
                (tone.base, [(-0.2, 0.44, 0.26), (0.02, 0.7, 0.24), (-0.36, 0.28, 0.17), (0.24, 0.42, 0.16)]),
                (tone.light, [(-0.1, 0.78, 0.12), (-0.3, 0.46, 0.11), (0.16, 0.52, 0.09)]),
            ] {
                var mass = Path()
                for (side, lift, size) in lobes {
                    mass.addEllipse(
                        in: CGRect(
                            x: base.x + (side - size) * width, y: base.y - (lift + size) * height,
                            width: size * 2 * width, height: size * 2 * height))
                }
                if color == tone.shade {
                    mass.addRect(
                        CGRect(x: base.x - width * 0.5, y: base.y - height * 0.3, width: width, height: height * 0.3))
                }
                fill(mass, with: .color(color))
            }
        }

        func middleEastFlame(_ base: SIMD2<Double>, width: Double, height: Double, _ tone: NativeMiddleEastTone) {
            let flame = Path.middleEastSmooth([
                (base.x - width * 0.3, base.y), (base.x - width * 0.5, base.y - height * 0.3),
                (base.x - width * 0.3, base.y - height * 0.7), (base.x, base.y - height),
                (base.x + width * 0.34, base.y - height * 0.66), (base.x + width * 0.5, base.y - height * 0.26),
                (base.x + width * 0.3, base.y),
            ])
            middleEastInside(flame, tone.base) { inner in
                inner.middleEastMold([
                    (
                        tone.shade,
                        [
                            (base.x + width * 0.1, base.y - height * 1.05),
                            (base.x + width * 0.7, base.y - height * 0.6),
                            (base.x + width * 0.7, base.y + 4), (base.x, base.y + 4),
                            (base.x + width * 0.16, base.y - height * 0.5),
                        ]
                    )
                ])
                for step in 0..<3 {
                    let level = base.y - height * (0.24 + 0.2 * Double(step))
                    inner.middleEastLine(
                        tone.light, 0.9,
                        [(base.x - width * 0.3, level), (base.x - width * 0.08, level - height * 0.13)])
                }
            }
        }

        func middleEastSwell(_ color: Color, _ waves: [SIMD3<Double>], height: Double = 1.5) {
            var crests = Path()
            for wave in waves {
                crests.move(to: CGPoint(x: wave.x, y: wave.y))
                crests.addQuadCurve(
                    to: CGPoint(x: wave.x + wave.z, y: wave.y),
                    control: CGPoint(x: wave.x + wave.z * 0.42, y: wave.y - height * 1.6))
                crests.addQuadCurve(
                    to: CGPoint(x: wave.x, y: wave.y),
                    control: CGPoint(x: wave.x + wave.z * 0.5, y: wave.y + height * 0.5))
            }
            fill(crests, with: .color(color))
        }

        func middleEastSea(top: Double, from left: Double, _ ink: NativeCountryInk) {
            let sea = Path { path in
                path.move(to: CGPoint(x: left, y: 133))
                path.addCurve(
                    to: CGPoint(x: left + 40, y: top), control1: CGPoint(x: left + 12, y: 131),
                    control2: CGPoint(x: left + 16, y: top + 0.6))
                path.addLine(to: CGPoint(x: 221, y: top))
                path.addLine(to: CGPoint(x: 221, y: 133))
            }
            middleEastInside(sea, ink.mid) { inner in
                let deep = 129 - top
                inner.middleEastMold([
                    (
                        ink.ridge,
                        [
                            (left - 6, 134), (left + 34, top + deep * 0.72), (left + 80, top + deep * 0.62),
                            (left + 126, top + deep * 0.76), (226, top + deep * 0.6), (230, 136), (120, 140),
                        ]
                    )
                ])
            }
        }

        func middleEastWake(_ stern: SIMD2<Double>, travel: Double, _ ink: NativeCountryInk) {
            for index in 0..<4 {
                let turn = travel * 7 + Double(index) / 4, part = turn - floor(turn)
                middleEastSwell(
                    ink.pale, [[stern.x - 3 - part * 17, stern.y - part * 0.6, 7 - part * 2.4]], height: 1.7 - part)
            }
        }
    }
#endif
