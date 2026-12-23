#if os(iOS)
    import SwiftUI

    enum NativeManxScene {
        static let hub = CGPoint(x: 160, y: 60)

        static let glen: NativeCountryDrawing = { context, ink in
            context.cloud(80, 32, width: 24, ink)
            context.westernEuropeShapes([
                (
                    ink.slope,
                    [(56, 118), (74, 104), (96, 92), (116, 80), (134, 74), (170, 70), (200, 60), (220, 56), (220, 118)]
                ),
                (ink.leaf, [(46, 124), (70, 110), (96, 104), (130, 100), (170, 98), (220, 88), (220, 124)]),
                (ink.westernEuropeMeadow, [(70, 110), (96, 104), (130, 100), (150, 99), (120, 108), (90, 116)]),
            ])
            for (left, base, height) in [(97.0, 114.0, 24.0), (107.0, 116.0, 28.0), (212.0, 106.0, 26.0)] {
                context.westernEuropeTree(CGPoint(x: left, y: base), height: height, ink)
            }
            for (left, base, height) in [(88.0, 116.0, 21.0), (117.0, 116.0, 25.0), (203.0, 104.0, 24.0)] {
                context.westernEuropeSpruce(CGPoint(x: left, y: base), height: height, ink)
            }
        }

        static func wheel(_ base: GraphicsContext, _ ink: NativeCountryInk, turn: Double) {
            var context = base
            context.clip(to: .box(100, 0, 120, 70.4))
            let red = ink.roof, radius = 43.0
            func rim(_ size: Double) -> CGRect {
                CGRect(x: hub.x - size, y: hub.y - size, width: size * 2, height: size * 2)
            }
            var spokes = Path()
            for spoke in 0..<24 {
                let angle = turn + Double(spoke) * .pi / 12
                spokes.move(to: hub)
                spokes.addLine(to: CGPoint(x: hub.x + cos(angle) * 38.4, y: hub.y + sin(angle) * 38.4))
            }
            context.stroke(spokes, with: .color(red), lineWidth: 1.3)
            context.stroke(Path(ellipseIn: rim(39.8)), with: .color(red), lineWidth: 5)
            context.stroke(Path(ellipseIn: rim(radius)), with: .color(ink.deep), lineWidth: 1.8)
            context.stroke(Path(ellipseIn: rim(36.9)), with: .color(ink.deep), lineWidth: 1.2)
            var buckets = Path()
            for bucket in 0..<48 {
                let angle = turn + Double(bucket) * .pi / 24
                buckets.move(to: CGPoint(x: hub.x + cos(angle) * 37.4, y: hub.y + sin(angle) * 37.4))
                buckets.addLine(to: CGPoint(x: hub.x + cos(angle + 0.05) * 42.6, y: hub.y + sin(angle + 0.05) * 42.6))
            }
            context.stroke(buckets, with: .color(ink.deep), lineWidth: 0.9)
            context.disc(hub, 6.4, ink.deep)
            context.disc(hub, 3.6, red)
            context.disc(hub, 1.4, ink.pale)
        }
    }
#endif
