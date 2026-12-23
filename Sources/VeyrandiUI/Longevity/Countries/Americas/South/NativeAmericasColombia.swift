#if os(iOS)
    import SwiftUI

    enum NativeColombiaScene {
        static let ridges: NativeCountryDrawing = { context, ink in
            context.americasLand(
                ink.haze, [(52, 132), (72, 94), (92, 72), (112, 62), (134, 54), (160, 60), (186, 48), (222, 44)])
            context.americasLand(ink.stone, [(134, 132), (150, 78), (168, 62), (188, 49), (222, 46)])
            context.americasCloud(ink.pale, 88, base: 84, width: 44)
            context.americasCloud(ink.pale, 160, base: 72, width: 48)
            context.americasLand(
                ink.slope, [(20, 132), (42, 112), (66, 96), (92, 88), (120, 92), (156, 76), (190, 78), (222, 66)])

            context.americasLand(ink.mid, [(116, 132), (134, 110), (154, 94), (178, 86), (200, 82), (222, 70)])
            context.americasFoliage(
                ink.leaf, ink.americasLeafShade,
                [
                    (178, 86, 13), (190, 84, 13), (204, 81, 14),
                    (218, 78, 14),
                ],
                floor: 104)
        }

        static let palms: NativeCountryDrawing = { context, ink in
            for (center, base, top) in [(96.0, 112.0, 52.0), (138.0, 110.0, 34.0), (186.0, 104.0, 28.0)] {
                waxPalm(&context, ink, foot: CGPoint(x: center, y: base), top: top, size: 11)
            }
            for (center, base, top) in [(114.0, 116.0, 30.0), (160.0, 112.0, 13.0), (209.0, 108.0, 24.0)] {
                waxPalm(&context, ink, foot: CGPoint(x: center, y: base), top: top, size: 16)
            }
            context.americasLand(ink.leaf, [(40, 132), (64, 118), (96, 110), (134, 106), (180, 104), (222, 94)])
            context.americasSmooth(
                ink.americasLeafShade, [(128, 132), (138, 118), (150, 107), (180, 104), (222, 94), (222, 132)])
            for (left, top) in [
                (74.0, 118.0), (84.0, 114.8), (94.0, 112.4), (104.0, 110.8), (114.0, 109.8), (124.0, 109.2),
            ] {
                context.americasBox(ink.americasWood, left, top - 5, 1.3, 7)
            }
            for drop in [3.6, 1.2] {
                context.americasBend(
                    ink.americasWood, 0.8, [(73, 119 - drop), (94, 112.6 - drop), (126, 108.8 - drop)])
            }
        }

        private static func waxPalm(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, foot: CGPoint, top: Double, size: Double
        ) {
            let width = size * 0.19
            context.americasShape(
                ink.pale,
                [
                    (foot.x - width * 0.6, foot.y), (foot.x - width * 0.44, top), (foot.x + width * 0.44, top),
                    (foot.x + width * 0.6, foot.y),
                ])
            context.americasShape(
                ink.slope,
                [
                    (foot.x + width * 0.14, foot.y), (foot.x + width * 0.1, top), (foot.x + width * 0.44, top),
                    (foot.x + width * 0.6, foot.y),
                ])
            for ring in stride(from: top + 12, to: foot.y - 3, by: 8) {
                context.americasBox(ink.mid, foot.x - width * 0.5, ring, width, 0.8)
            }
            let crown = (Double(foot.x), top + 1)
            for (side, drop, lift) in [
                (-0.5, 0.9, 0.2), (0.5, 0.92, 0.2), (-0.16, 0.8, 0.05), (0.2, 0.78, 0.05), (-0.82, 0.62, 0.36),
                (0.82, 0.64, 0.36),
            ] {
                context.americasFrond(
                    ink.americasLeafShade, crown, (side * size, drop * size, lift * size), thickness: 0.42)
            }
            for (side, drop, lift) in [
                (-1.0, 0.2, 0.44), (1.0, 0.22, 0.44), (-0.84, -0.24, 0.32), (0.86, -0.22, 0.32), (-0.42, -0.58, 0.16),
                (0.44, -0.56, 0.16),
            ] {
                context.americasFrond(ink.leaf, crown, (side * size, drop * size, lift * size), thickness: 0.42)
            }
        }

        static let farm: NativeCountryDrawing = { context, ink in
            context.americasFoliage(
                ink.leaf, ink.americasLeafShade, [(146, 104, 14), (212, 98, 16), (222, 100, 16)], floor: 126)
            context.americasBush(ink, 141, base: 126, width: 22)
            context.americasBush(ink, 131, base: 127, width: 15)
            context.americasBox(ink.pale, 150, 98, 48, 27)
            context.americasBox(ink.stone, 188, 98, 18, 27)
            context.americasShape(ink.roof, [(144, 100), (156, 85), (196, 85), (211, 100)])
            context.americasShape(ink.americasSandShade, [(188, 100), (186, 85), (196, 85), (211, 100)])
            for left in stride(from: 152.0, to: 186, by: 5) {
                context.americasLine(ink.americasSandShade, 0.8, [(left + 4.6, 86), (left, 99)])
            }
            for (left, top) in [(154.0, 102.0), (165.0, 102.0), (176.0, 102.0), (154.0, 115.4), (176.0, 115.4)] {
                context.americasBox(ink.accent, left - 1, top - 1, 7, 8.6)
                context.americasBox(ink.deep, left, top, 5, 6.6)
            }
            context.americasBox(ink.roof, 165, 114.6, 6, 10.4)
            context.americasBox(ink.americasWood, 146, 111.4, 62, 1.8)
            for left in stride(from: 147.0, to: 208, by: 3.6) { context.americasBox(ink.roof, left, 107, 1, 4.6) }
            context.americasBox(ink.roof, 146, 106, 62, 1.4)
            for left in [147.0, 160.4, 173.8, 187.2, 205.0] { context.americasBox(ink.americasWood, left, 99, 1.6, 26) }
            for (center, color) in [(151.0, ink.accent), (182.0, ink.roof), (193.0, ink.accent)] {
                context.americasGrass(ink.leaf, [(center, 125.4, 6)])
                for side in [-2.0, 1.6] { context.disc(CGPoint(x: center + side, y: 120), 1.2, color) }
            }
            context.americasLand(ink.americasSandShade, [(28, 132), (56, 126.6), (100, 124.6), (222, 124.2)])
            context.americasLand(ink.americasSand, [(40, 132), (70, 128), (120, 126.4), (222, 126.2)])
            context.ground(ink)
        }

        static let jeep: NativeCountryTravel = { context, ink, travel in
            let distance = 54 * travel
            let local = context.americasPlaced(CGPoint(x: 18 + distance, y: 129 + sin(travel * 44) * 0.4))
            load(local, ink)
            local.americasShape(
                ink.accent, [(-1, -17), (19, -17), (19, -7), (25, -7), (25, -17.6), (39.6, -16.4), (41, -6), (-1, -6)])
            local.americasBox(ink.deep, 19, -15, 6, 8)
            local.americasBox(ink.americasWood, -1, -9, 20, 1.2)
            local.americasBox(ink.americasWood, 26.4, -13.6, 11, 1)
            local.americasLine(ink.ridge, 1.4, [(25.4, -17), (22.8, -28)])
            local.americasShape(ink.haze, [(24.6, -18), (22.6, -27), (24, -27), (26, -18)])
            local.americasShape(ink.americasWood, [(-2, -28), (0, -30), (23, -29.4), (24.6, -27.4)])
            local.americasLine(ink.ridge, 1.1, [(0.4, -17), (0.4, -28)])
            local.americasOval(ink.americasWood, 19.6, -18.4, 3.6, 4.4)
            local.americasBox(ink.pale, 39.4, -15.4, 2.2, 8)
            for top in [-14.0, -12.0, -10.0] { local.americasBox(ink.ridge, 39.6, top, 2, 0.9) }
            local.disc(CGPoint(x: 38.4, y: -13.4), 1.8, ink.pale)
            local.americasBox(ink.ridge, -3, -7, 47, 1.8)
            local.americasTire(ink, CGPoint(x: -2.6, y: -12), radius: 4.4, turn: 0)
            for center in [7.4, 33.6] {
                local.americasShape(
                    ink.americasWood, [(center - 7, -6), (center - 5, -11.4), (center + 5, -11.4), (center + 7, -6)])
                local.americasTire(
                    ink, CGPoint(x: center, y: -5), radius: 5, turn: NativeAmericasGait.turn(distance, radius: 5))
            }
        }

        private static func load(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            for (left, top) in [(0.6, -25.0), (9.0, -24.6)] {
                context.americasBlob(
                    ink.americasSand,
                    [
                        (left, top + 8.4), (left - 0.6, top + 4), (left + 1, top), (left + 8, top),
                        (left + 9.6, top + 4), (left + 9, top + 8.4),
                    ])
                context.americasBend(
                    ink.americasSandShade, 0.9, [(left + 3, top + 1), (left + 3.8, top + 4), (left + 3, top + 7.6)])
            }
            context.americasBlob(ink.pale, [(1, -30), (1.6, -36), (11, -36.4), (12, -30)])
            context.americasBlob(ink.americasSand, [(12, -30), (12.4, -35), (21, -35), (22, -30)])
            for (left, lean) in [(3.0, -6.0), (6.6, -7.0), (10.2, -6.6), (13.8, -6.0)] {
                context.americasBend(ink.leaf, 2.4, [(left, -36), (left + 2.4, -39), (left + 6, -36 + lean * 0.4)])
            }
            context.americasLine(ink.ridge, 0.8, [(11.6, -30), (11.8, -36)])
        }
    }
#endif
