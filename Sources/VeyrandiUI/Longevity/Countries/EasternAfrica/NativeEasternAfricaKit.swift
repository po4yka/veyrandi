#if os(iOS)
    import SwiftUI

    extension NativeCountryInk {
        var easternAfricaStraw: Color { accent.mix(with: pale, by: 0.42) }
        var easternAfricaClay: Color { roof.mix(with: pale, by: 0.3) }
        var easternAfricaBush: Color { leaf.mix(with: deep, by: 0.3) }
    }

    extension Path {
        static func easternAfricaCurve(_ points: [(Double, Double)]) -> Path {
            let spots = points.map { CGPoint(x: $0.0, y: $0.1) }, count = spots.count
            return Path { outline in
                outline.move(to: spots[0])
                for index in 0..<count {
                    let before = spots[(index + count - 1) % count], start = spots[index]
                    let end = spots[(index + 1) % count], after = spots[(index + 2) % count]
                    outline.addCurve(
                        to: end,
                        control1: CGPoint(x: start.x + (end.x - before.x) / 6, y: start.y + (end.y - before.y) / 6),
                        control2: CGPoint(x: end.x - (after.x - start.x) / 6, y: end.y - (after.y - start.y) / 6))
                }
                outline.closeSubpath()
            }
        }

        static func easternAfricaDome(_ center: Double, base: Double, width: Double, height: Double) -> Path {
            Path {
                $0.move(to: CGPoint(x: center - width / 2, y: base))
                $0.addCurve(
                    to: CGPoint(x: center, y: base - height),
                    control1: CGPoint(x: center - width * 0.52, y: base - height * 0.6),
                    control2: CGPoint(x: center - width * 0.3, y: base - height))
                $0.addCurve(
                    to: CGPoint(x: center + width / 2, y: base),
                    control1: CGPoint(x: center + width * 0.3, y: base - height),
                    control2: CGPoint(x: center + width * 0.52, y: base - height * 0.6))
                $0.closeSubpath()
            }
        }
    }

    extension GraphicsContext {
        func easternAfricaPlaced(_ left: Double, _ base: Double, scale: Double = 1) -> GraphicsContext {
            var copy = self
            copy.translateBy(x: left, y: base)
            copy.scaleBy(x: scale, y: abs(scale))
            return copy
        }

        func easternAfricaShade(_ shape: Path, _ light: Color, from edge: Double, _ dark: Color) {
            fill(shape, with: .color(light))
            var inside = self
            inside.clip(to: shape)
            inside.fill(.box(edge, -200, 400, 600), with: .color(dark))
        }

        func easternAfricaLine(_ points: [(Double, Double)], _ width: Double, _ color: Color) {
            var line = Path()
            line.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
            stroke(line, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }

        func easternAfricaLegs(_ hips: [(Double, Double, Double)], step: Double, _ color: Color) {
            for (index, hip) in hips.enumerated() {
                let swing = index.isMultiple(of: 2) ? step : -step, half = hip.2 / 2
                fill(
                    .polygon([
                        (hip.0 - half, hip.1), (hip.0 + half, hip.1), (hip.0 + swing + half * 0.75, 0),
                        (hip.0 + swing - half * 0.75, 0),
                    ]), with: .color(color))
            }
        }

        func easternAfricaPapyrus(_ center: Double, base: Double, height: Double, _ ink: NativeCountryInk) {
            for (lean, share) in [(-0.34, 0.72), (-0.14, 0.95), (0.1, 1.0), (0.3, 0.8)] {
                let tip = CGPoint(x: center + lean * height, y: base - share * height)
                easternAfricaLine([(center + lean * 5, base), (tip.x, tip.y)], 1, ink.leaf)
                var plume = Path()
                plume.move(to: CGPoint(x: tip.x, y: tip.y + 2))
                plume.addArc(
                    center: tip, radius: 3.6, startAngle: .degrees(170), endAngle: .degrees(10), clockwise: false)
                plume.closeSubpath()
                fill(plume, with: .color(ink.leaf))
            }
        }

        func easternAfricaBanana(_ center: Double, base: Double, height: Double, _ ink: NativeCountryInk) {
            let crown = CGPoint(x: center, y: base - height * 0.45)
            easternAfricaLine([(center, base), (crown.x, crown.y)], 2.4, ink.easternAfricaBush)
            for (side, rise) in [(-0.5, 0.1), (0.5, 0.1), (-0.36, 0.42), (0.36, 0.42), (0.05, 0.58)] {
                var blade = Path()
                blade.move(to: crown)
                let tip = CGPoint(x: center + side * height, y: crown.y - rise * height)
                blade.addQuadCurve(
                    to: tip, control: CGPoint(x: center + side * height * 0.3, y: crown.y - (rise + 0.32) * height))
                blade.addQuadCurve(
                    to: crown, control: CGPoint(x: center + side * height * 0.7 + 1.6, y: crown.y - rise * height * 0.3)
                )
                fill(blade, with: .color(ink.leaf))
            }
        }
    }

    enum NativeEasternAfricaGait {
        static func step(_ travel: Double, _ reach: Double) -> Double { sin(travel * 40) * reach }
    }
#endif
