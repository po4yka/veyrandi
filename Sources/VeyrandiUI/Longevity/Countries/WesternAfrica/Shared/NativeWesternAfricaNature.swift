#if os(iOS)
    import SwiftUI

    extension NativeCountryInk {
        var westAfricaSand: Color { pale.mix(with: accent, by: 0.24) }
        var westAfricaSandShade: Color { pale.mix(with: roof, by: 0.42) }
        var westAfricaHide: Color { deep.mix(with: roof, by: 0.3) }
    }

    extension CGRect {
        static func westAfrica(_ left: Double, _ top: Double, _ width: Double, _ height: Double) -> CGRect {
            CGRect(x: left, y: top, width: width, height: height)
        }
    }

    extension GraphicsContext {
        func westAfricaDots(_ color: Color, _ dots: [(Double, Double, Double)]) {
            var path = Path()
            for (left, top, radius) in dots {
                path.addEllipse(in: .westAfrica(left - radius, top - radius, radius * 2, radius * 2))
            }
            fill(path, with: .color(color))
        }

        func westAfricaBoxes(_ color: Color, _ frames: [CGRect]) {
            var path = Path()
            for frame in frames { path.addRect(frame) }
            fill(path, with: .color(color))
        }

        func westAfricaLancets(_ color: Color, _ frames: [CGRect], pointed: Bool = true) {
            var path = Path()
            for frame in frames {
                let spring = frame.minY + frame.width * (pointed ? 0.85 : 0.5)
                path.move(to: CGPoint(x: frame.minX, y: frame.maxY))
                path.addLine(to: CGPoint(x: frame.minX, y: spring))
                if pointed {
                    path.addQuadCurve(
                        to: CGPoint(x: frame.midX, y: frame.minY),
                        control: CGPoint(x: frame.minX, y: frame.minY + frame.width * 0.3))
                    path.addQuadCurve(
                        to: CGPoint(x: frame.maxX, y: spring),
                        control: CGPoint(x: frame.maxX, y: frame.minY + frame.width * 0.3))
                } else {
                    path.addArc(
                        center: CGPoint(x: frame.midX, y: spring), radius: frame.width / 2, startAngle: .degrees(180),
                        endAngle: .degrees(0), clockwise: false)
                }
                path.addLine(to: CGPoint(x: frame.maxX, y: frame.maxY))
                path.closeSubpath()
            }
            fill(path, with: .color(color))
        }

        func westAfricaFoliage(_ ink: NativeCountryInk, _ lobes: [(Double, Double, Double)]) {
            for (color, shift, size) in [(ink.westAfricaForest, 0.0, 1.0), (ink.leaf, -0.17, 0.8)] {
                var path = Path()
                for (left, top, radius) in lobes {
                    let half = radius * size, middle = CGPoint(x: left + shift * radius, y: top + shift * radius)
                    path.addEllipse(
                        in: .westAfrica(middle.x - half * 0.95, middle.y - half * 0.7, half * 1.9, half * 1.4))
                    for index in 0..<8 {
                        let angle = Double(index) * .pi / 4 + left * 0.7
                        let bump = half * (0.34 + Double(index * 3 % 4) * 0.045)
                        path.addEllipse(
                            in: .westAfrica(
                                middle.x + cos(angle) * half * 0.8 - bump, middle.y + sin(angle) * half * 0.56 - bump,
                                bump * 2, bump * 2))
                    }
                }
                fill(path, with: .color(color))
            }
            var light = Path()
            for (left, top, radius) in lobes where radius >= 4.5 {
                for (side, rise, size) in [(-0.62, -0.18, 0.13), (-0.42, -0.46, 0.16), (-0.08, -0.56, 0.12)] {
                    light.addEllipse(
                        in: .westAfrica(
                            left + side * radius - size * radius * 1.4, top + rise * radius - size * radius * 0.8,
                            size * radius * 2.8, size * radius * 1.6))
                }
            }
            fill(light, with: .color(ink.westAfricaMeadow))
        }

        func westAfricaGrass(_ color: Color, _ tufts: [(Double, Double, Double)]) {
            var path = Path()
            for (left, base, height) in tufts {
                for (side, reach) in [(-0.62, 0.62), (-0.3, 0.9), (0.02, 1.0), (0.34, 0.86), (0.66, 0.6)] {
                    path.move(to: CGPoint(x: left + side * height * 0.5 - height * 0.1, y: base))
                    path.addLine(to: CGPoint(x: left + side * height, y: base - reach * height))
                    path.addLine(to: CGPoint(x: left + side * height * 0.5 + height * 0.1, y: base))
                    path.closeSubpath()
                }
            }
            fill(path, with: .color(color))
        }

        func westAfricaPalm(
            _ center: Double, base: Double, height: Double, lean: Double = 4, _ ink: NativeCountryInk
        ) {
            let crown = CGPoint(x: center + lean, y: base - height), reach = max(height * 0.36, 8)
            let bend = CGPoint(x: center, y: base - height * 0.6)
            var trunk = Path()
            trunk.move(to: CGPoint(x: center - 1.4, y: base))
            trunk.addQuadCurve(to: CGPoint(x: crown.x - 0.7, y: crown.y), control: CGPoint(x: bend.x - 1, y: bend.y))
            trunk.addLine(to: CGPoint(x: crown.x + 0.7, y: crown.y))
            trunk.addQuadCurve(to: CGPoint(x: center + 1.4, y: base), control: CGPoint(x: bend.x + 1, y: bend.y))
            fill(trunk, with: .color(ink.westAfricaThatchShade))
            westAfricaFronds(
                ink.westAfricaForest, crown, reach,
                [(-0.74, -0.4, 0.2), (0.74, -0.44, 0.2), (-0.98, 0.04, 0.3), (0.98, 0.02, 0.3), (0.1, -0.7, 0.14)])
            westAfricaFronds(
                ink.leaf, crown, reach,
                [(-0.94, 0.5, 0.42), (0.92, 0.52, 0.42), (-0.5, 0.8, 0.34), (0.48, 0.82, 0.34), (-0.4, -0.62, 0.16)])
            westAfricaDots(
                ink.westAfricaThatch,
                [(crown.x - 1.3, crown.y + 1.4, 1.1), (crown.x + 1.2, crown.y + 1.6, 1.1)])
        }

        private func westAfricaFronds(
            _ color: Color, _ crown: CGPoint, _ reach: Double, _ fronds: [(Double, Double, Double)]
        ) {
            var path = Path()
            for (side, drop, lift) in fronds {
                let tip = CGPoint(x: crown.x + side * reach, y: crown.y + drop * reach)
                let length = (side * side + drop * drop).squareRoot(), sign = side < 0 ? -1.0 : 1.0
                let across = (drop / length * sign, -side / length * sign)
                let middle = CGPoint(x: (crown.x + tip.x) / 2, y: (crown.y + tip.y) / 2)
                path.move(to: crown)
                path.addQuadCurve(
                    to: tip,
                    control: CGPoint(
                        x: middle.x + across.0 * (lift + 0.16) * reach, y: middle.y + across.1 * (lift + 0.16) * reach))
                path.addQuadCurve(
                    to: crown,
                    control: CGPoint(
                        x: middle.x + across.0 * (lift - 0.16) * reach, y: middle.y + across.1 * (lift - 0.16) * reach))
            }
            fill(path, with: .color(color))
        }

        func westAfricaHut(
            _ ink: NativeCountryInk, _ frame: CGRect, wall: (Color, Color), door: Bool = true
        ) {
            let middle = frame.midX, half = frame.width / 2, eave = frame.minY + frame.height * 0.58
            let left = frame.minX + frame.width * 0.13, right = frame.maxX - frame.width * 0.13
            westAfricaBox(wall.1, left, eave - 3, right - left, frame.maxY - eave + 3)
            westAfricaBox(wall.0, left, eave - 3, (right - left) * 0.66, frame.maxY - eave + 3)
            if door {
                let width = frame.width * 0.18
                westAfricaLancets(
                    ink.ground, [.westAfrica(middle - width * 0.9, eave - 1, width, frame.maxY - eave + 1)],
                    pointed: false)
            }
            westAfricaTeeth(
                ink.westAfricaThatch, .westAfrica(frame.minX, eave - 0.6, half * 1.3, 2.4), count: 9, raised: false)
            westAfricaTeeth(
                ink.westAfricaThatchShade, .westAfrica(frame.minX + half * 1.3, eave - 0.6, half * 0.7, 2.4), count: 5,
                raised: false)
            var cone = Path(), shade = Path()
            let peak = CGPoint(x: middle, y: frame.minY), drop = eave - frame.minY
            cone.move(to: peak)
            cone.addQuadCurve(
                to: CGPoint(x: frame.minX, y: eave), control: CGPoint(x: middle - half * 0.34, y: eave - drop * 0.42))
            cone.addQuadCurve(to: CGPoint(x: frame.maxX, y: eave), control: CGPoint(x: middle, y: eave + 2.4))
            cone.addQuadCurve(to: peak, control: CGPoint(x: middle + half * 0.34, y: eave - drop * 0.42))
            shade.move(to: peak)
            shade.addQuadCurve(
                to: CGPoint(x: middle + half * 0.3, y: eave + 0.9),
                control: CGPoint(x: middle + half * 0.1, y: eave - drop * 0.5))
            shade.addLine(to: CGPoint(x: frame.maxX, y: eave))
            shade.addQuadCurve(to: peak, control: CGPoint(x: middle + half * 0.34, y: eave - drop * 0.42))
            fill(cone, with: .color(ink.westAfricaThatch))
            fill(shade, with: .color(ink.westAfricaThatchShade))
            for ring in [0.44, 0.7] {
                let reach = half * ring * 0.72, top = frame.minY + drop * ring
                westAfricaLine(
                    ink.westAfricaThatchShade, 0.8,
                    [(middle - reach, top), (middle - reach * 0.3, top + 1.1), (middle + reach * 0.3, top + 1)])
            }
            westAfricaBox(ink.westAfricaThatchShade, middle - 0.9, frame.minY - 2.6, 1.8, 4)
        }

        func westAfricaWalk(
            _ color: Color, hoof: Color, _ hips: [(Double, Double, Double)], width: Double, _ travel: Double
        ) {
            var limbs = Path(), hooves = Path()
            for (center, top, phase) in hips {
                let swing = sin(travel * 10 * .pi + phase)
                let lift = max(0, cos(travel * 10 * .pi + phase)) * abs(sin(travel * 5 * .pi)) * 1.4
                let foot = center - top * 0.24 * swing, knee = center - top * 0.05 * swing + lift, sole = -lift
                limbs.move(to: CGPoint(x: center - width * 0.75, y: top))
                limbs.addLine(to: CGPoint(x: center + width * 0.75, y: top))
                limbs.addLine(to: CGPoint(x: knee + width * 0.48, y: top * 0.48))
                limbs.addLine(to: CGPoint(x: foot + width * 0.42, y: sole))
                limbs.addLine(to: CGPoint(x: foot - width * 0.42, y: sole))
                limbs.addLine(to: CGPoint(x: knee - width * 0.48, y: top * 0.48))
                limbs.closeSubpath()
                hooves.addRect(.westAfrica(foot - width * 0.46, sole - 1.5, width * 1.05, 1.5))
            }
            fill(limbs, with: .color(color))
            fill(hooves, with: .color(hoof))
        }
    }
#endif
