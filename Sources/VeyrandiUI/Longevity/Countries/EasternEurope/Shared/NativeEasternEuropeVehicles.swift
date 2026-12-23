#if os(iOS)
    import SwiftUI

    extension NativeEasternEuropeBrush {
        func wheel(_ center: Double, _ base: Double, radius: Double, spokes: Int, turn: Double = 0) {
            oval(ink.deep, center - radius, base - radius * 2, radius * 2, radius * 2)
            oval(ink.pale, center - radius + 1.1, base - radius * 2 + 1.1, radius * 2 - 2.2, radius * 2 - 2.2)
            rays(CGPoint(x: center, y: base - radius), radius - 0.8, count: spokes, width: 0.8, turn)
            oval(ink.deep, center - 1, base - radius - 1, 2, 2)
        }

        func roller(_ center: Double, _ base: Double, _ radius: Double, _ turn: Double) {
            oval(ink.deep, center - radius, base - radius * 2, radius * 2, radius * 2)
            let hub = radius * 0.62
            oval(ink.stone, center - hub, base - radius - hub, hub * 2, hub * 2)
            rays(CGPoint(x: center, y: base - radius), hub, count: 2, width: 0.7, turn)
        }

        private func rays(_ hub: CGPoint, _ reach: Double, count: Int, width: Double, _ turn: Double) {
            var path = Path()
            for index in 0..<count {
                let angle = turn + Double(index) * .pi / Double(count)
                let side = cos(angle) * reach, lift = sin(angle) * reach
                path.move(to: CGPoint(x: hub.x - side, y: hub.y - lift))
                path.addLine(to: CGPoint(x: hub.x + side, y: hub.y + lift))
            }
            context.stroke(path, with: .color(ink.deep), style: StrokeStyle(lineWidth: width, lineCap: .round))
        }

        func cask(_ center: Double, _ middle: Double, _ radius: Double) {
            let wood = dim(ink.accent, 0.12)
            oval(dim(ink.accent, 0.6), center - radius, middle - radius, radius * 2, radius * 2)
            let face = radius - 1.1
            oval(wood, center - face, middle - face, face * 2, face * 2)
            for offset in [-0.36, 0.36] {
                line(
                    dim(ink.accent, 0.4), 0.7,
                    [(center + offset * face, middle - face * 0.8), (center + offset * face, middle + face * 0.8)])
            }
        }

        func puffs(_ left: Double, _ top: Double, _ phase: Double, drift: Double = -20) {
            for index in 0..<4 {
                let age = (phase + Double(index) / 4).truncatingRemainder(dividingBy: 1)
                let size = 1.3 + 4.2 * sin(.pi * min(age * 1.05, 0.86))
                oval(ink.haze, left + drift * age - size, top - 13 * age - size * 0.8, size * 2, size * 1.6)
            }
        }
    }
#endif
