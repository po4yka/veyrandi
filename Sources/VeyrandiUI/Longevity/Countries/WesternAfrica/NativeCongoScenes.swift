#if os(iOS)
    import SwiftUI

    enum NativeCongoKinshasaScene {
        static let volcano: NativeCountryDrawing = { context, ink in
            for (left, top, width) in [
                (156.0, 26.0, 16.0), (162.0, 17.0, 20.0), (176.0, 10.0, 26.0), (194.0, 7.0, 34.0),
            ] {
                context.westAfricaOval(ink.haze, left, top, width, 14)
            }
            context.westAfricaShape(
                ink.slope,
                [
                    (48, 132), (66, 108), (80, 84), (88, 76), (93, 64), (99, 60), (104, 68), (111, 72), (122, 92),
                    (150, 132),
                ])
            context.westAfricaShape(
                ink.stone, [(99, 60), (93, 64), (88, 76), (94, 74), (97, 82), (103, 74), (104, 68)])
            context.westAfricaOval(ink.deep, 147, 35, 37, 9)
            context.westAfricaOval(ink.accent, 151, 37.4, 29, 5)
            context.westAfricaCurve(
                ink.mid,
                [
                    (70, 134), (104, 110), (128, 78), (142, 50), (147.6, 39.4), (156, 43), (166, 44), (176, 43),
                    (183.6, 39.4), (190, 50), (204, 76), (232, 104), (232, 138),
                ])
            context.westAfricaCurve(
                ink.ridge,
                [
                    (166, 44), (176, 43), (183.6, 39.4), (190, 50), (204, 76), (232, 104), (232, 138), (180, 132),
                    (176, 96), (180, 70), (172, 54),
                ])
            for points in [
                [(152.0, 46.0), (146.0, 62.0), (134.0, 82.0)], [(160.0, 47.0), (157.0, 66.0), (150.0, 90.0)],
                [(148.0, 74.0), (140.0, 92.0)],
            ] {
                context.westAfricaLine(ink.slope, 1.3, points)
            }
        }

        static let forest: NativeCountryDrawing = { context, ink in
            for (left, top, width) in [
                (82.0, 108.0, 26.0), (100.0, 101.0, 28.0), (122.0, 97.0, 30.0), (146.0, 99.0, 28.0),
                (166.0, 92.0, 32.0), (190.0, 86.0, 40.0),
            ] {
                context.westAfricaOval(ink.westAfricaForest, left, top, width, 46)
            }
            for (left, top, width) in [
                (108.0, 113.0, 24.0), (128.0, 109.0, 26.0), (150.0, 112.0, 24.0), (170.0, 106.0, 28.0),
                (194.0, 101.0, 32.0),
            ] {
                context.westAfricaOval(ink.leaf, left, top, width, 40)
            }
        }

        static let bananas: NativeCountryDrawing = { context, ink in
            context.westAfricaBanana(166, base: 130, height: 30, ink)
            context.westAfricaBanana(202, base: 130, height: 44, ink)
            context.ground(ink)
        }

        static func okapi(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let local = context.westAfricaLocal(22 + 74 * travel, 129)
            for (center, phase) in [(7.0, 2.4), (20.0, 0.6), (3.6, 0.4), (24.0, 2.8)] {
                let foot = center + 2.4 * sin(travel * 10 * .pi + phase)
                local.westAfricaLegs(ink.pale, [(center, -17, phase)], width: 3, reach: 2.4, travel)
                for band in 0..<4 {
                    let part = 0.16 + Double(band) * 0.2
                    local.westAfricaBox(
                        ink.deep, center + (foot - center) * part - 1.6 + part * 0.5, -17 * (1 - part), 3.2 - part, 1.5)
                }
            }
            let coat = ink.westAfricaThatchShade
            local.westAfricaCurve(
                coat,
                [
                    (0, -18), (2, -22.4), (10, -23.6), (18, -25.6), (23, -31), (28, -39.6), (32, -42.6), (36, -41),
                    (41.4, -36.6), (40.4, -34.4), (34.6, -35.4), (31, -29), (27, -18.6), (21, -15.4), (10, -14.6),
                    (2, -14.4),
                ])
            local.westAfricaCurve(ink.pale, [(35, -40.4), (41.4, -36.6), (40.4, -34.4), (35, -35.4)])
            local.westAfricaCurve(coat, [(29.4, -40), (24.4, -44.6), (26, -39.4), (30, -37.6)])
            local.westAfricaLine(ink.deep, 1.3, [(32.4, -41.6), (31, -44)])
            local.disc(CGPoint(x: 34, y: -39.4), 0.8, ink.deep)
            local.westAfricaLine(ink.deep, 1.1, [(0.6, -20), (-1.4, -16), (-1, -11)])
            for (left, top) in [(1.0, -19.0), (1.4, -16.6)] {
                local.westAfricaBox(ink.pale, left, top, 5, 1)
            }
        }
    }

    enum NativeCongoBrazzavilleScene {
        static let plateau: NativeCountryDrawing = { context, ink in
            for (left, top, width) in [
                (108.0, 34.0, 22.0), (124.0, 28.0, 24.0), (142.0, 31.0, 20.0), (156.0, 24.0, 26.0),
                (176.0, 27.0, 24.0), (194.0, 18.0, 30.0),
            ] {
                context.westAfricaOval(ink.westAfricaForest, left, top, width, 18)
            }
            context.westAfricaShape(
                ink.westAfricaClayShade, [(104, 42), (150, 36), (220, 27), (220, 132), (96, 132), (100, 90)])
            for (center, top, half) in [
                (120.0, 38.0, 20.0), (148.0, 34.0, 20.0), (178.0, 30.0, 22.0), (208.0, 26.0, 22.0),
            ] {
                spire(context, (ink.westAfricaClay, ink.roof), ink, (center, top, half))
            }
            context.westAfricaShape(
                ink.westAfricaMeadow,
                [
                    (106, 42), (116, 37), (150, 32.6), (184, 29), (220, 24), (220, 29), (184, 34), (150, 38), (120, 43),
                ])
        }

        private static func spire(
            _ context: GraphicsContext, _ colors: (Color, Color), _ ink: NativeCountryInk,
            _ place: (Double, Double, Double)
        ) {
            let (center, top, half) = place
            let shape = Path.westAfricaCurve([
                (center - half * 1.1, 136), (center - half * 0.72, top + 44), (center - half * 0.42, top + 14),
                (center - half * 0.12, top), (center + half * 0.2, top + 1), (center + half * 0.5, top + 16),
                (center + half * 0.8, top + 46), (center + half * 1.1, 136),
            ])
            context.fill(shape, with: .color(colors.0))
            var clipped = context
            clipped.clip(to: shape)
            clipped.westAfricaCurve(
                colors.1,
                [
                    (center + half * 0.1, top - 4), (center + half * 0.24, top + 20), (center + half * 0.06, top + 44),
                    (center + half * 0.4, 140), (center + half * 1.4, 140), (center + half * 1.4, top - 4),
                ])
            for (drop, height) in [(20.0, 2.4), (36.0, 1.6), (48.0, 3.0)] {
                clipped.westAfricaShape(
                    ink.pale.mix(with: ink.roof, by: 0.35),
                    [
                        (center - half * 1.2, top + drop + 2), (center, top + drop),
                        (center + half * 1.2, top + drop + 3),
                        (center + half * 1.2, top + drop + height + 3), (center, top + drop + height),
                        (center - half * 1.2, top + drop + height + 2),
                    ])
            }
        }

        static let cliffs: NativeCountryDrawing = { context, ink in
            for (center, top, half) in [
                (86.0, 84.0, 15.0), (106.0, 66.0, 17.0), (190.0, 58.0, 18.0), (134.0, 62.0, 19.0), (163.0, 72.0, 17.0),
                (214.0, 64.0, 18.0),
            ] {
                spire(context, (ink.roof, ink.westAfricaClayShade), ink, (center, top, half))
            }
        }

        static let jungle: NativeCountryDrawing = { context, ink in
            for (left, top, width) in [
                (58.0, 114.0, 26.0), (78.0, 108.0, 26.0), (98.0, 112.0, 24.0), (116.0, 106.0, 28.0),
                (140.0, 110.0, 26.0), (160.0, 104.0, 30.0), (186.0, 107.0, 24.0), (202.0, 100.0, 30.0),
            ] {
                context.westAfricaOval(ink.westAfricaForest, left, top, width, 40)
            }
            for (left, top, width) in [
                (44.0, 121.0, 24.0), (66.0, 118.0, 24.0), (88.0, 121.0, 26.0), (110.0, 117.0, 26.0),
                (134.0, 120.0, 24.0), (154.0, 116.0, 28.0), (180.0, 119.0, 24.0), (198.0, 113.0, 32.0),
            ] {
                context.westAfricaOval(ink.leaf, left, top, width, 30)
            }
            context.palm(150, base: 126, height: 34, lean: -5, ink)
            context.palm(182, base: 124, height: 42, lean: 5, ink)
            context.ground(ink)
        }

        static func parrots(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, start) in [(34.0, 74.0), (54.0, 60.0), (54.0, 82.0)].enumerated() {
                let local = context.westAfricaLocal(
                    start.0 + 27 * travel + Double(index) * 2, start.1 - 36 * travel, scale: 1.05)
                let flap = 0.35 + 0.65 * sin(travel * 30 * .pi + 1.2 + Double(index) * 0.8)
                local.westAfricaCurve(
                    ink.ridge, [(-3, 0), (1, -5 * flap), (-1, -12 * flap), (3, -8 * flap), (5, -1), (1, 1)])
                local.westAfricaShape(ink.roof, [(-5, -1), (-13, 1), (-12.4, 4), (-5, 2.4)])
                local.westAfricaCurve(
                    ink.stone, [(-7, 0), (-1, -3), (6, -4), (10, -4.4), (12, -1.6), (8, 2), (1, 3.4)])
                local.westAfricaCurve(
                    ink.mid, [(-4, 0), (-2, -5 * flap), (-6, -13 * flap), (0, -9 * flap), (4, 0), (0, 1.4)])
                local.westAfricaCurve(ink.pale, [(8, -4), (11, -3.6), (11.4, -1.6), (8.4, -1.4)])
                local.westAfricaShape(ink.deep, [(11, -3.6), (14, -1.8), (12.4, 0.6), (11, -1)])
                local.disc(CGPoint(x: 9.6, y: -2.8), 0.6, ink.deep)
            }
        }
    }
#endif
