#if os(iOS)
    import SwiftUI

    enum NativeUzbekistanScene {
        static let domes: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            context.sun(CGPoint(x: 63, y: 52), radius: 12, ink)
            for center in [111.0, 189.0] {
                brush.block(ink.pale, center - 10, 50, 20, 24)
                for index in 0..<4 {
                    let left = center - 9 + Double(index) * 5
                    brush.shape(ink.mid, [(left, 60), (left + 1.6, 56), (left + 3.2, 60), (left + 1.6, 64)])
                }
                brush.box(ink.accent, center - 10, 51, 20, 1.2)
                context.dome(center, base: 51, width: 25, height: 27, ink.mid)
                for (side, lean) in [(-9.0, -7.4), (-4.4, -3.6), (0.0, 0.0), (4.4, 3.6), (9.0, 7.4)] {
                    brush.thread(ink.slope, 1.2, [(center + side, 50), (center + lean * 1.2, 40), (center, 25.4)])
                }
                brush.box(ink.accent, center - 0.6, 19, 1.2, 6)
            }
        }

        static let madrasah: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.box(ink.pale, 88, 70, 124, 50)
            for left in [94.0, 178.0] {
                for index in 0..<2 {
                    let center = left + 6.6 + Double(index) * 14
                    for base in [92.0, 117.0] {
                        brush.box(ink.mid, center - 6, base - 20, 12, 21)
                        brush.ogee(ink.pale, center, base, 10, 18)
                        brush.ogee(ink.ridge, center, base, 7.4, 15)
                    }
                }
            }
            for center in [86.0, 214.0] {
                brush.shape(ink.pale, [(center - 4, 28), (center + 4, 28), (center + 5, 120), (center - 5, 120)])
                brush.shape(ink.stone, [(center + 1.4, 28), (center + 4, 28), (center + 5, 120), (center + 1.8, 120)])
                for index in 0..<8 {
                    let top = 34 + Double(index) * 10.6
                    brush.shape(
                        ink.mid,
                        [
                            (center - 4.4, top + 4), (center + 4.4, top), (center + 4.4, top + 3),
                            (center - 4.4, top + 7),
                        ])
                }
                brush.shape(ink.pale, [(center - 6.4, 22), (center + 6.4, 22), (center + 4, 29), (center - 4, 29)])
                brush.box(ink.accent, center - 6.4, 20.6, 12.8, 1.8)
            }
            portal(brush)
        }

        private static func portal(_ brush: NativeEasternEuropeBrush) {
            let ink = brush.ink
            brush.box(ink.pale, 124, 28, 52, 92)
            brush.box(ink.ridge, 126.4, 30.4, 47.2, 89.6)
            for index in 0..<9 {
                let top = 33 + Double(index) * 9.6
                for left in [127.4, 169.4] {
                    brush.shape(
                        ink.slope,
                        [(left, top + 2.6), (left + 1.7, top), (left + 3.4, top + 2.6), (left + 1.7, top + 5.2)])
                }
            }
            brush.box(ink.pale, 132, 33, 36, 87)
            brush.box(ink.mid, 133.2, 34.2, 33.6, 85.8)
            for center in [139.0, 161.0] {
                brush.oval(ink.accent, center - 3.2, 38, 6.4, 6.4)
                brush.oval(ink.pale, center - 1.4, 39.8, 2.8, 2.8)
            }
            brush.ogee(ink.pale, 150, 120, 31, 76)
            brush.ogee(ink.stone, 150, 120, 27, 72)
            brush.ogee(ink.ridge, 150, 120, 20, 58)
            brush.box(ink.pale, 141, 84, 18, 1.6)
            brush.ogee(ink.deep, 150, 120, 11, 29)
        }

        static let terrace: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            for (center, height) in [(66.0, 26.0), (78.0, 34.0)] {
                context.tree(center, base: 121, height: height, ink)
            }
            for (left, top) in [(52.0, 119.0), (42.0, 122.4), (30.0, 125.8)] {
                brush.box(ink.pale, left, top, 220 - left, 3.4)
                brush.box(ink.stone, left, top + 1.8, 220 - left, 1.6)
            }
            context.ground(ink)
        }

        static func arba(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let brush = NativeEasternEuropeBrush(context, ink).moved(26 + 62 * travel, 129)
            brush.line(ink.deep, 1.3, [(2, -9.6), (42, -9.6)])
            for (left, top) in [(3.0, -19.0), (10.0, -19.6), (17.0, -19.0), (6.6, -24.4), (13.6, -24.6)] {
                brush.oval(ink.accent, left, top, 8, 7.4)
                brush.oval(ink.pale, left + 3.4, top, 1.2, 7.4)
            }
            brush.shape(ink.roof, [(0, -15), (28, -15), (26, -9), (2, -9)])
            brush.wheel(14, 0, radius: 8.4, spokes: 4)
            brush.moved(31, 0, scale: 0.72).horse(ink.ridge, ink.deep, phase: travel * 26, reach: 2)
            brush.shape(ink.ridge, [(45, -19), (43.2, -25), (47.2, -20)])
        }
    }
#endif
