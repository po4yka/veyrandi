#if os(iOS)
    import SwiftUI

    enum NativeCostaRicaScene {
        static let volcano: NativeCountryDrawing = { context, ink in
            context.americasLand(ink.slope, [(22, 132), (46, 112), (70, 96), (92, 88), (112, 94), (140, 108)])
            context.americasLand(ink.haze, [(150, 118), (184, 84), (204, 76), (224, 82)])
            for (left, top, width) in [
                (142.0, 20.0, 9.0), (145.0, 14.0, 13.0), (152.0, 9.0, 16.0), (163.0, 7.0, 20.0), (177.0, 9.0, 15.0),
            ] {
                context.americasOval(ink.haze, left, top, width, width * 0.62)
            }
            context.americasShape(
                ink.mid,
                [
                    (64, 116), (86, 101), (102, 86), (116, 70), (127, 54), (135, 39), (141, 27), (145, 25), (149, 29),
                    (153, 25), (157, 29), (164, 42), (173, 56), (186, 72), (200, 86), (222, 100), (222, 116),
                ])
            context.americasShape(
                ink.ridge,
                [
                    (149, 29), (153, 25), (157, 29), (164, 42), (173, 56), (186, 72), (200, 86), (222, 100), (222, 116),
                    (168, 116), (164, 92), (156, 76), (158, 58), (151, 44),
                ])
            context.americasShape(
                ink.deep, [(141, 27), (145, 25), (149, 29), (153, 25), (157, 29), (152, 32), (145, 31)])
            slopes(&context, ink)
        }

        private static func slopes(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            let light: [NativeAmericasPoints] = [
                [(143, 32), (146, 33), (140, 50), (132, 68), (126, 76), (131, 58)],
                [(147, 34), (150, 35), (149, 54), (143, 72), (141, 88), (136, 80), (143, 58)],
                [(118, 72), (123, 66), (118, 80), (108, 94), (102, 94)],
            ]
            for flow in light { context.americasShape(ink.slope, flow) }
            let dim: [NativeAmericasPoints] = [
                [(156, 36), (166, 54), (178, 72), (184, 84), (172, 76), (160, 54)],
                [(158, 66), (166, 80), (170, 96), (164, 92)],
            ]
            for flow in dim { context.americasShape(ink.mid, flow) }

            context.americasShape(
                ink.americasLeafShade,
                [
                    (64, 116), (86, 101), (96, 92), (104, 97), (112, 90), (122, 99), (132, 92), (140, 101), (152, 94),
                    (164, 102), (176, 92), (188, 98), (200, 88), (222, 100), (222, 118),
                ])
        }

        static let forest: NativeCountryDrawing = { context, ink in
            context.americasShape(ink.mid, [(24, 132), (40, 118), (222, 118), (222, 132)])
            context.americasFoliage(
                ink.leaf, ink.americasLeafShade,
                [
                    (52, 111, 11), (62, 107, 14), (76, 103, 17), (92, 100, 19), (110, 98, 20), (128, 99, 19),
                    (146, 97, 21),
                    (166, 95, 22),
                ], floor: 119)
            for (center, base, height) in [(84.0, 119.0, 26.0), (118.0, 118.0, 30.0), (154.0, 118.0, 32.0)] {
                context.americasTree(ink, center, base: base, height: height)
            }
            context.americasRipples(ink.pale, [(50, 122, 16), (88, 125, 22), (128, 122, 14), (62, 127, 10)])
            for (left, width) in [(76.0, 14.0), (112.0, 14.0)] { context.americasBox(ink.ridge, left, 120, width, 1) }
        }

        static let leaves: NativeCountryDrawing = { context, ink in
            context.americasLand(ink.americasLeafShade, [(132, 132), (152, 124), (178, 118), (222, 108)])
            for (root, lean, rise) in [
                (206.0, -26.0, 46.0), (212.0, -8.0, 60.0), (217.0, 6.0, 50.0), (202.0, -40.0, 26.0),
            ] {
                blade(&context, ink, root: CGPoint(x: root, y: 129), lean: lean, rise: rise)
            }
            heliconia(&context, ink, root: CGPoint(x: 172, y: 129), top: CGPoint(x: 177, y: 86))
            for (root, lean, rise) in [(166.0, -16.0, 24.0), (178.0, 15.0, 22.0), (186.0, 18.0, 15.0)] {
                blade(&context, ink, root: CGPoint(x: root, y: 129), lean: lean, rise: rise)
            }
            context.americasGrass(ink.leaf, [(144, 129, 7), (156, 129, 8)])
            context.ground(ink)
        }

        private static func blade(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, root: CGPoint, lean: Double, rise: Double
        ) {
            let tip = (root.x + lean, root.y - rise), wide = rise * 0.17
            let middle = (root.x + lean * 0.4, root.y - rise * 0.56)
            context.americasBlob(
                ink.leaf,
                [
                    (root.x, root.y), (root.x + lean * 0.12 - wide * 0.5, root.y - rise * 0.24),
                    (middle.0 - wide, middle.1), (tip.0, tip.1), (tip.0, tip.1), (middle.0 + wide, middle.1),
                    (root.x + lean * 0.12 + wide * 0.5, root.y - rise * 0.24),
                ])
            context.americasBlob(
                ink.americasLeafShade,
                [
                    (root.x, root.y), (middle.0, middle.1), (tip.0, tip.1), (tip.0, tip.1), (middle.0 + wide, middle.1),
                    (root.x + lean * 0.12 + wide * 0.5, root.y - rise * 0.24),
                ])
            context.americasBend(
                ink.americasLeafLight, 0.8, [(root.x, root.y), middle, (tip.0 - lean * 0.06, tip.1 + rise * 0.08)])
        }

        private static func heliconia(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, root: CGPoint, top: CGPoint
        ) {
            context.americasBend(
                ink.americasLeafLight, 1.6, [(root.x, root.y), (root.x - 1, (root.y + top.y) / 2), (top.x, top.y)])
            for index in 0..<6 {
                let place = CGPoint(x: top.x - Double(index) * 0.7, y: top.y + Double(index) * 4.6)
                let side = index % 2 == 0 ? 1.0 : -1.0, size = 9 + Double(index) * 0.8
                context.americasShape(
                    ink.roof,
                    [
                        (place.x - side, place.y + 3.4), (place.x + side * size * 0.6, place.y),
                        (place.x + side * size, place.y - 5), (place.x + side * 1, place.y - 0.6),
                    ])
                context.americasShape(
                    ink.accent,
                    [
                        (place.x + side * size * 0.3, place.y), (place.x + side * size, place.y - 5),
                        (place.x + side * size * 0.34, place.y - 2.2),
                    ])
            }
        }

        static let morpho: NativeCountryTravel = { context, ink, travel in
            let beat = 0.62 + 0.38 * cos(travel * 30)
            let place = CGPoint(x: 38 + 46 * travel, y: 86 - 34 * travel + sin(travel * 15) * 3)
            let local = context.americasPlaced(place, scale: 1.12, turn: 24)
            for side in [-1.0, 1] {
                var half = local
                half.scaleBy(x: side * beat, y: 1)
                half.americasBlob(
                    ink.deep, [(0, -2), (4, -12), (12, -19), (20, -18), (21, -11), (15, -3), (7, 1), (0, 2)])
                half.americasBlob(ink.deep, [(0, 0), (9, -1), (16, 3), (17, 10), (11, 16), (5, 13), (1, 7)])
                half.americasBlob(ink.slope, [(1, -2), (5, -10), (12, -15), (16, -13), (14, -6), (7, -1), (1, 1)])
                half.americasBlob(ink.haze, [(3, -4), (7, -9), (12, -12), (12, -7), (7, -3)])
                half.americasBlob(ink.slope, [(1, 1), (8, 1), (13, 4), (13, 9), (9, 12), (4, 9)])
                half.americasBlob(ink.haze, [(3, 2), (8, 3), (10, 6), (7, 8), (3, 6)])
                for (left, top) in [(17.4, -14.6), (18, -10.6), (14.4, 8), (11.6, 12)] {
                    half.americasOval(ink.pale, left, top, 1.5, 1.5)
                }
            }
            local.americasPill(ink.deep, -1.3, -6, 2.6, 14)
            local.disc(CGPoint(x: 0, y: -7), 1.7, ink.deep)
            for side in [-1.0, 1] { local.americasBend(ink.deep, 0.7, [(0, -8), (side * 1.6, -12), (side * 4, -14)]) }
        }
    }
#endif
