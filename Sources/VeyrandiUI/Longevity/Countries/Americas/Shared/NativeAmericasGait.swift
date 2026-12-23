#if os(iOS)
    import SwiftUI

    enum NativeAmericasGait {
        static let walk = [0.0, 0.5, 0.25, 0.75]
        static let trot = [0.0, 0.5, 0.5, 0.0]

        static func step(_ distance: Double, stride: Double, phase: Double, lift: Double) -> CGPoint {
            let part = distance / (stride / 0.3) + phase
            let cycle = part - part.rounded(.down)
            guard cycle >= 0.6 else { return CGPoint(x: stride * (1 - cycle / 0.3), y: 0) }
            let swing = (cycle - 0.6) / 0.4
            return CGPoint(x: stride * (2 * swing - 1), y: -lift * sin(swing * .pi))
        }

        static func turn(_ distance: Double, radius: Double) -> Double { distance / radius * 180 / .pi }
    }

    extension GraphicsContext {
        func americasLeg(
            _ paint: (coat: Color, hoof: Color), hip: CGPoint, step: CGPoint, bend: Double, width: Double
        ) {
            let foot = CGPoint(x: hip.x + step.x, y: step.y)
            let knee = (
                hip.x + step.x * 0.42 + bend * (1 - step.y * 0.35), hip.y + (foot.y - hip.y) * 0.52 + step.y * 0.3
            )
            let ankle = (foot.x, foot.y - width * 0.4)
            americasShape(
                paint.coat,
                [
                    (hip.x - width * 0.72, hip.y), (hip.x + width * 0.72, hip.y), (knee.0 + width * 0.42, knee.1),
                    (ankle.0 + width * 0.32, ankle.1), (ankle.0 - width * 0.32, ankle.1),
                    (knee.0 - width * 0.4, knee.1),
                ])
            americasShape(
                paint.hoof,
                [
                    (foot.x - width * 0.38, foot.y - width * 0.55), (foot.x + width * 0.34, foot.y - width * 0.55),
                    (foot.x + width * 0.56, foot.y), (foot.x - width * 0.44, foot.y),
                ])
        }

        func americasWheel(
            _ paint: (rim: Color, spoke: Color), center: CGPoint, radius: Double, spokes: Int, turn: Double
        ) {
            stroke(
                Path(
                    ellipseIn: CGRect(
                        x: center.x - radius + 0.6, y: center.y - radius + 0.6, width: radius * 2 - 1.2,
                        height: radius * 2 - 1.2)), with: .color(paint.rim), lineWidth: 1.2)
            var bars = Path()
            for index in 0..<spokes {
                let angle = (turn + Double(index) * 360 / Double(spokes)) * .pi / 180
                bars.move(to: center)
                bars.addLine(
                    to: CGPoint(x: center.x + cos(angle) * (radius - 1), y: center.y + sin(angle) * (radius - 1)))
            }
            stroke(bars, with: .color(paint.spoke), lineWidth: 0.8)
            disc(center, radius * 0.24, paint.rim)
        }

        func americasTire(_ ink: NativeCountryInk, _ center: CGPoint, radius: Double, turn: Double) {
            disc(center, radius, ink.deep)
            disc(center, radius * 0.56, ink.stone)
            let local = americasPlaced(center, turn: turn)
            for (left, top) in [(-0.34, -0.1), (0.14, -0.1), (-0.1, -0.34), (-0.1, 0.14)] {
                local.americasBox(ink.ridge, left * radius, top * radius, radius * 0.2, radius * 0.2)
            }
        }

        func americasWake(_ ink: NativeCountryInk, stern: CGPoint, bow: Double, travel: Double) {
            let drift = sin(travel * 26) * 1.2
            for (back, drop, width) in [(-9.0, 0.0, 10.0), (-17.0, 2.0, 12.0), (-5.0, 3.6, 9.0)] {
                americasPill(ink.pale, stern.x + back + drift, stern.y + drop, width, 1.1)
            }
            americasShape(
                ink.pale,
                [
                    (bow - 5, stern.y + 1), (bow - 1, stern.y - 1.4 - abs(drift) * 0.4), (bow + 2.4, stern.y - 0.6),
                    (bow + 5.4 + drift * 0.5, stern.y + 1),
                ])
        }
    }
#endif
