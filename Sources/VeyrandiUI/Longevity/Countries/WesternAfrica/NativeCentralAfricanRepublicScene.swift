#if os(iOS)
    import SwiftUI

    enum NativeCentralAfricanRepublicScene {
        static let forest: NativeCountryDrawing = { context, ink in
            for (left, top, width) in [
                (74.0, 82.0, 32.0), (94.0, 68.0, 34.0), (118.0, 62.0, 34.0), (142.0, 56.0, 36.0), (168.0, 60.0, 34.0),
                (192.0, 52.0, 40.0),
            ] {
                context.westAfricaOval(ink.westAfricaForest, left, top, width, 80)
            }
            for (center, top, width) in [
                (98.0, 50.0, 28.0), (132.0, 26.0, 42.0), (174.0, 12.0, 48.0), (212.0, 32.0, 36.0),
            ] {
                context.westAfricaShape(
                    ink.pale,
                    [(center - 1.4, top + 8), (center + 1.4, top + 8), (center + 2.4, 110), (center - 2.4, 110)])
                context.westAfricaLine(ink.pale, 1.4, [(center, top + 24), (center - width * 0.28, top + 9)])
                context.westAfricaLine(ink.pale, 1.4, [(center, top + 28), (center + width * 0.3, top + 11)])
                context.westAfricaOval(ink.leaf, center - width * 0.5, top + 4, width * 0.62, width * 0.27)
                context.westAfricaOval(ink.leaf, center - width * 0.06, top + 6, width * 0.58, width * 0.25)
                context.westAfricaOval(ink.leaf, center - width * 0.3, top, width * 0.62, width * 0.3)
            }
            for (left, top, width) in [
                (60.0, 98.0, 28.0), (80.0, 90.0, 26.0), (100.0, 94.0, 26.0), (120.0, 86.0, 28.0), (144.0, 92.0, 26.0),
                (164.0, 84.0, 30.0), (190.0, 88.0, 36.0),
            ] {
                context.westAfricaOval(ink.leaf, left, top, width, 60)
            }
        }

        static let clearing: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(ink.haze, [(26, 138), (62, 114), (120, 109), (180, 107), (232, 108), (232, 142)])
            context.westAfricaOval(ink.mid, 122, 112, 92, 12)
            context.westAfricaBox(ink.pale, 136, 119, 14, 0.9)
            context.westAfricaBox(ink.pale, 188, 116.4, 12, 0.9)
            for (left, base, scale) in [(202.0, 118.0, 0.92), (160.0, 117.0, 0.56)] {
                var local = context.westAfricaLocal(left, base, scale: scale)
                local.scaleBy(x: -1, y: 1)
                body(local, ink, 0)
            }
        }

        static let sedge: NativeCountryDrawing = { context, ink in
            for (left, height) in [
                (148.0, 7.0), (156.0, 9.0), (184.0, 8.0), (194.0, 12.0), (204.0, 14.0), (213.0, 11.0),
            ] {
                for blade in 0..<4 {
                    let offset = Double(blade) * 2.2 - 3.3
                    context.westAfricaShape(
                        ink.leaf,
                        [
                            (left + offset * 0.5 - 1, 130), (left + offset * 1.5, 130 - height),
                            (left + offset * 0.5 + 1, 130),
                        ])
                }
            }
            context.ground(ink)
        }

        private static func body(_ local: GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            local.westAfricaLegs(ink.ridge, [(10, -12, 2.3), (25, -12, 0.7)], width: 5, reach: 2, travel)
            local.westAfricaLegs(ink.mid, [(5, -13, 0.4), (30, -13, 2.8)], width: 5.4, reach: 2, travel)
            local.westAfricaCurve(
                ink.mid,
                [
                    (0.6, -16), (4, -25), (13, -29), (23, -28), (30, -32), (37, -30), (41, -23), (43, -14), (43.4, -5),
                    (40.8, -1.6), (39.4, -3.4), (40, -8), (37.6, -15), (32, -13), (21, -8.8), (8, -9), (1.6, -11),
                ])
            local.westAfricaCurve(
                ink.slope, [(25, -29), (32, -28.6), (34, -22), (32, -14.6), (27.6, -12.6), (24.4, -18), (23, -25)])
            local.westAfricaLine(ink.pale, 1.5, [(37.6, -17.4), (39, -12), (39.4, -7.4)])
            local.disc(CGPoint(x: 37, y: -23.6), 0.8, ink.deep)
            local.westAfricaLine(ink.mid, 1.1, [(1.2, -20), (-1.4, -14), (-1, -8)])
        }

        static func elephant(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            body(context.westAfricaLocal(20 + 56 * travel, 129, scale: 1.1), ink, travel)
        }
    }
#endif
