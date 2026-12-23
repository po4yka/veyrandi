#if os(iOS)
    import SwiftUI

    enum NativeGuianaScene {
        static let forest: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 82, y: 54), radius: 12, ink)
            context.americasLand(ink.haze, [(36, 132), (58, 100), (84, 86), (116, 82), (150, 76), (222, 70)])
            context.americasLand(ink.slope, [(26, 132), (46, 112), (70, 98), (100, 94), (140, 90), (222, 84)])
            context.americasFoliage(
                ink.leaf.mix(with: ink.slope, by: 0.45), ink.americasLeafShade.mix(with: ink.slope, by: 0.45),
                [
                    (62, 100, 14), (76, 95, 16), (92, 91, 18), (110, 88, 19), (128, 85, 20), (190, 88, 12),
                    (194, 98, 10), (200, 78, 22),
                    (218, 76, 22),
                ], floor: 114)
            context.americasFoliage(
                ink.leaf, ink.americasLeafShade,
                [
                    (50, 111, 11), (61, 107, 14), (74, 103, 16), (90, 101, 18), (108, 99, 19), (126, 97, 19),
                    (184, 107, 9), (187, 99, 11), (196, 95, 20), (214, 92, 22),
                ], floor: 121)
            context.americasBush(ink, 182, base: 124, width: 20)
        }

        static let kapok: NativeCountryDrawing = { context, ink in
            context.americasShape(
                ink.stone,
                [
                    (148, 124), (155, 114), (158.6, 100), (159.6, 80), (159.4, 50), (167.4, 50), (167.6, 80),
                    (169, 100),
                    (173, 114), (182, 124),
                ])
            context.americasShape(
                ink.mid,
                [(164.6, 124), (165, 100), (164.4, 50), (167.4, 50), (167.6, 80), (169, 100), (173, 114), (182, 124)])
            context.americasShape(ink.pale, [(148, 124), (155, 114), (158.6, 100), (160, 104), (157, 118), (153, 124)])
            context.americasShape(ink.ridge, [(160, 124), (162, 108), (164, 124)])
            context.americasShape(ink.ridge, [(168, 124), (168.4, 112), (173, 124)])
            for reach: NativeAmericasPoints in [
                [(163, 56), (150, 46), (128, 38)], [(163, 60), (142, 56), (120, 48)],
                [(164, 54), (178, 44), (202, 38)],
                [(164, 60), (186, 54), (210, 48)], [(163, 54), (160, 40), (152, 30)],
                [(164, 54), (170, 40), (180, 28)],
            ] {
                context.americasBend(ink.stone, 2.6, reach)
                context.americasBend(ink.mid, 0.9, reach.map { ($0.0 + 0.4, $0.1 + 1) })
            }
            context.americasFoliage(
                ink.leaf, ink.americasLeafShade, [(118, 36, 22), (134, 27, 26), (213, 34, 24), (198, 26, 26)])
            context.americasFoliage(ink.leaf, ink.americasLeafShade, [(150, 19, 27), (168, 14, 30), (185, 19, 26)])
            for (left, top, length) in [(140.0, 50.0, 26.0), (190.0, 50.0, 30.0), (178.0, 44.0, 20.0)] {
                context.americasBend(
                    ink.leaf, 1, [(left, top - 6), (left + 1.4, top + length * 0.5), (left, top + length)])
            }

        }

        static let river: NativeCountryDrawing = { context, ink in
            carbet(&context, ink)
            context.americasLand(ink.americasSandShade, [(66, 132), (92, 123.6), (130, 121), (222, 120)], floor: 126)
            context.americasFoliage(
                ink.leaf, ink.americasLeafShade,
                [(82, 115, 10), (93, 112, 12), (216, 108, 17)], floor: 124)
            context.americasShape(ink.mid, [(20, 132), (32, 123.4), (222, 123.4), (222, 132)])
            context.americasRipples(ink.pale, [(104, 125.6, 18), (150, 127, 22), (190, 125.4, 14)])
            for (root, lean, rise) in [(196.0, -9.0, 24.0), (203.0, 3.0, 30.0), (210.0, 10.0, 22.0)] {
                context.americasBend(
                    ink.americasLeafLight, 1.3,
                    [(root, 130), (root + lean * 0.4, 130 - rise * 0.6), (root + lean, 130 - rise)])
                context.americasBlob(
                    ink.leaf,
                    [
                        (root + lean - 7, 130 - rise + 4), (root + lean - 5, 130 - rise - 3),
                        (root + lean, 130 - rise - 1), (root + lean + 5, 130 - rise - 3),
                        (root + lean + 7, 130 - rise + 4), (root + lean, 130 - rise + 7),
                    ])
            }
            context.ground(ink)
        }

        private static func carbet(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            for left in [111.0, 121.0, 131.0, 141.0] { context.americasBox(ink.americasWood, left, 104, 1.6, 19) }
            context.americasBox(ink.americasLeafShade, 112, 106, 30, 10)
            for left in [114.0, 125.0] {
                context.americasBend(ink.roof, 2, [(left, 108), (left + 4.6, 113), (left + 9, 108)])
            }
            context.americasBox(ink.americasWood, 109, 118, 36, 2)
            let thatch = ink.americasWood.mix(with: ink.pale, by: 0.34)
            context.americasShape(thatch, [(104, 107), (117, 91), (137, 91), (150, 107)])
            context.americasShape(ink.americasWood, [(136, 107), (132, 91), (137, 91), (150, 107)])
            for (left, top) in [(112.0, 101.0), (118.0, 95.0), (120.0, 102.0), (126.0, 96.0), (128.0, 103.0)] {
                context.americasLine(ink.americasWood, 0.9, [(left, top), (left - 1, top + 3.2)])
            }
        }

        static let pirogue: NativeCountryTravel = { context, ink, travel in
            let place = CGPoint(x: 8 + 30 * travel, y: 123.4 + sin(travel * 21) * 0.5)
            context.americasWake(ink, stern: CGPoint(x: place.x + 4, y: 124), bow: place.x + 58, travel: travel)
            let local = context.americasPlaced(place, turn: -1.4 + sin(travel * 21 + 1) * 0.8)
            for left in [20.0, 38.0] { local.americasBox(ink.ridge, left, -20, 1.1, 16) }
            local.americasSmooth(
                ink.pale, [(15, -18.6), (22, -21.4), (36, -21.6), (43, -19), (42, -17.4), (17, -17), (15, -18.6)])
            local.americasBox(ink.stone, 17, -18.4, 25, 1.4)
            for (left, color) in [(14.0, ink.accent), (24.4, ink.leaf), (32.0, ink.americasSand)] {
                local.americasBox(color, left, -10, 6.6, 6)
                local.americasBox(ink.ridge, left, -7.4, 6.6, 1)
            }
            local.americasSmooth(
                ink.accent,
                [
                    (0, -5.6), (14, -4.8), (34, -4.8), (52, -7), (68, -14), (70, -13.4), (62, -4), (50, 2), (8, 2),
                    (0, -5.6),
                ])
            local.americasSmooth(
                ink.americasWood, [(4, -1), (30, 0), (50, -0.6), (62, -4), (50, 2.2), (8, 2.2), (4, -1)])
            for (index, color) in [ink.leaf, ink.pale, ink.roof, ink.leaf].enumerated() {
                let left = 47 + Double(index) * 4.4, top = -5.4 - Double(index) * 1.5
                local.americasShape(color, [(left, top + 3.6), (left + 2.2, top), (left + 4.2, top + 2.6)])
            }
            local.americasLine(ink.pale, 1, [(4, -3.2), (24, -2.4), (44, -3)])
            local.americasShape(ink.deep, [(-3.6, -12), (2, -12), (3, -5), (-2.6, -5)])
            local.americasBox(ink.stone, -3.6, -12.8, 6, 1.6)
            local.americasLine(ink.deep, 1.5, [(-0.6, -6), (-1.4, 2.4)])
            local.americasLine(ink.ridge, 1.2, [(2, -9.6), (8, -10.6)])
        }
    }
#endif
