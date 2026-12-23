#if os(iOS)
    import SwiftUI

    enum NativeFalklandsScene {
        static let hills: NativeCountryDrawing = { context, ink in
            context.americasCloud(ink.haze, 98, base: 40, width: 38)
            context.americasCloud(ink.haze, 64, base: 56, width: 26)
            context.americasLand(ink.haze, [(48, 132), (72, 92), (96, 80), (118, 74), (146, 80), (180, 70), (222, 60)])
            context.americasLand(
                ink.slope, [(24, 132), (46, 110), (72, 98), (104, 94), (140, 92), (176, 82), (222, 74)])
            for rock: NativeAmericasPoints in [
                [(96, 81), (102, 75), (108, 78), (114, 72), (121, 77), (126, 78)],
                [(196, 68), (203, 60), (209, 64), (216, 57), (224, 62), (224, 66)],
            ] { context.americasShape(ink.stone, rock) }
            let homes: [(CGRect, Color, Color)] = [
                (CGRect(x: 95, y: 92, width: 19, height: 12), ink.pale, ink.roof),
                (CGRect(x: 116, y: 90, width: 16, height: 12), ink.americasSand, ink.leaf),
                (CGRect(x: 156, y: 92, width: 23, height: 12), ink.pale, ink.ridge),
            ]
            for home in homes { house(&context, ink, frame: home.0, wall: home.1, roof: home.2) }
        }

        private static func house(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, frame: CGRect, wall: Color, roof: Color
        ) {
            let left = frame.minX, top = frame.minY, width = frame.width, gable = width * 0.36
            context.americasBox(wall, left, top, width, frame.height)
            context.americasBox(wall.mix(with: ink.mid, by: 0.4), left + gable, top, width - gable, frame.height)
            context.americasShape(wall, [(left, top + 0.4), (left + gable / 2, top - 7), (left + gable, top + 0.4)])
            context.americasShape(
                roof,
                [
                    (left + gable / 2 - 0.6, top - 8), (left + width - 1.6, top - 8), (left + width + 1.4, top + 1),
                    (left + gable + 0.4, top + 1),
                ])
            context.americasLine(roof, 1.3, [(left - 1, top + 1), (left + gable / 2, top - 7.6)])
            context.americasBox(ink.americasSandShade, left + width * 0.7, top - 12, 2.6, 5)
            context.americasBox(ink.deep, left + gable * 0.3, top + 3, gable * 0.4, 4)
            for place in [0.46, 0.78] { context.americasBox(ink.deep, left + width * place, top + 4, 2.8, 4) }
            context.americasBox(ink.americasWood, left + width * 0.62, top + 4, 2.6, frame.height - 4)
        }

        static let whalebone: NativeCountryDrawing = { context, ink in
            context.americasLand(ink.leaf, [(34, 132), (60, 114), (90, 105), (126, 102), (170, 101), (222, 95)])
            context.americasLand(ink.americasLeafShade, [(150, 132), (166, 116), (190, 107), (222, 102)])
            for (center, width) in [(106.0, 13.0), (119.0, 14.0), (182.0, 14.0)] {
                context.americasFoliage(
                    ink.leaf, ink.americasLeafShade,
                    [
                        (center - width * 0.3, 105, width * 0.5), (center + width * 0.3, 105, width * 0.5),
                        (center, 102, width * 0.6),
                    ], floor: 113)
                for (side, top) in [(-0.4, 107.0), (-0.12, 104.0), (0.16, 105.4), (0.4, 107.6)] {
                    context.disc(CGPoint(x: center + width * side, y: top), 1.2, ink.accent)
                }
            }
            jaw(&context, ink, foot: CGPoint(x: 148, y: 114), top: CGPoint(x: 174, y: 37), color: ink.mid)
            jaw(&context, ink, foot: CGPoint(x: 201, y: 114), top: CGPoint(x: 174, y: 37), color: ink.mid)
            jaw(&context, ink, foot: CGPoint(x: 136, y: 122), top: CGPoint(x: 175, y: 31), color: ink.stone)
            jaw(&context, ink, foot: CGPoint(x: 209, y: 122), top: CGPoint(x: 174, y: 31), color: ink.slope)
            context.americasBox(ink.stone, 170.6, 33, 8, 3)
            context.americasBox(ink.ridge, 172, 36, 5, 1.6)
            for (center, base) in [(148.0, 114.0), (201.0, 114.0), (136.0, 122.0), (209.0, 122.0)] {
                context.americasShape(
                    ink.mid,
                    [(center - 6, base + 3), (center - 5, base - 3), (center + 5, base - 3), (center + 6, base + 3)])
                context.americasShape(
                    ink.ridge,
                    [
                        (center + 1.4, base + 3), (center + 1.4, base - 3), (center + 5, base - 3),
                        (center + 6, base + 3),
                    ])
            }
        }

        private static func jaw(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, foot stand: CGPoint, top: CGPoint, color: Color
        ) {
            let foot = stand.x, base = stand.y
            let side = foot < top.x ? -1.0 : 1.0, rise = base - top.y
            let outer: NativeAmericasPoints = [
                (foot + side * 3.6, base), (foot + side * 7, base - rise * 0.3),
                (foot + side * 3.4, base - rise * 0.62),
                (top.x + side * 14, top.y + rise * 0.1), (top.x, top.y),
            ]
            let inner: NativeAmericasPoints = [
                (top.x, top.y + 5), (top.x + side * 10, top.y + rise * 0.16), (foot - side * 1.6, base - rise * 0.58),
                (foot + side * 0.4, base - rise * 0.3), (foot - side * 3, base),
            ]
            context.americasSmooth(color, outer + inner)
            context.americasBend(
                color.mix(with: ink.mid, by: 0.36), 1.3,
                [
                    (foot - side * 1, base - 4), (foot + side * 2.4, base - rise * 0.3), (foot, base - rise * 0.56),
                    (top.x + side * 14, top.y + rise * 0.17),
                ])
        }

        static let shore: NativeCountryDrawing = { context, ink in
            context.americasLand(ink.haze, [(20, 132), (44, 124), (84, 120), (136, 121), (222, 118)])
            context.americasLand(ink.americasSand, [(30, 132), (62, 126.6), (110, 125), (222, 124)])
            context.americasStones(ink, [(118, 128, 9), (128, 129, 13), (186, 128.6, 10)])
            for (center, height) in [
                (148.0, 10.0), (156.0, 13.0), (165.0, 11.0), (198.0, 12.0), (207.0, 15.0), (216.0, 12.0),
            ] {
                context.americasGrass(ink.americasLeafShade, [(center, 129, height)])
                context.americasGrass(ink.americasLeafLight, [(center + 2.4, 129, height * 0.7)])
            }
            context.ground(ink)
        }

        static let penguins: NativeCountryTravel = { context, ink, travel in
            for (start, size, phase) in [(31.0, 0.84, 0.35), (5.0, 1.0, 0.0)] {
                let distance = 40 * travel
                let sway = sin((distance / 15 + phase) * 2 * .pi)
                let local = context.americasPlaced(CGPoint(x: start + distance, y: 129), scale: size)
                for (side, color) in [(-1.0, ink.deep), (1.0, ink.ridge)] {
                    let lift = max(0, sway * side) * 2.6
                    local.americasShape(
                        color,
                        [
                            (6.4 + side * 2.4 + lift, -4 - lift), (9.8 + side * 2.4 + lift, -4 - lift),
                            (13.4 + side * 2.4 + lift, -lift), (6 + side * 2.4 + lift, -lift),
                        ])
                }
                penguin(local.americasPlaced(CGPoint(x: 8, y: -2.4), turn: 3 + sway * 4), ink, swing: sway * 7)
            }
        }

        private static func penguin(_ body: GraphicsContext, _ ink: NativeCountryInk, swing: Double) {
            body.americasShape(ink.deep, [(-6, -4), (-10.4, 2), (-3, 0)])
            body.americasSmooth(
                ink.mid,
                [
                    (-6.4, -4), (-7.4, -14), (-5, -25), (-2, -31), (3, -31), (5, -24), (7, -12), (4, 0), (-4, 0),
                    (-6.4, -4),
                ])
            body.americasSmooth(
                ink.pale,
                [(-0.6, -1), (-1.4, -12), (0.4, -25), (3, -31), (6.6, -25), (9, -13), (6.8, -2), (3, 0.6), (-0.6, -1)])
            body.americasBlob(ink.accent, [(0.8, -28), (2.6, -31.4), (5.4, -29.4), (6.4, -25), (4, -24.4)])
            body.americasBlob(
                ink.deep, [(-3, -31), (-3.4, -36), (0.6, -40), (5, -39), (6.6, -36), (5, -32), (2.4, -30), (0, -28.6)])
            body.americasBlob(ink.accent, [(-1.6, -31), (-1.4, -35.4), (1, -36.6), (1.4, -33), (0.6, -29.4)])
            body.americasBend(ink.deep, 1.5, [(5.6, -37), (9, -37.6), (12.4, -36.2)])
            body.americasLine(ink.accent, 0.9, [(6.6, -36.4), (10, -36.4)])
            body.disc(CGPoint(x: 3.6, y: -37), 0.7, ink.pale)
            let wing = body.americasPlaced(CGPoint(x: -1.4, y: -26), turn: 6 + swing)
            wing.americasSmooth(ink.deep, [(-2, 0), (-3.4, 9), (-2, 18), (0.4, 17), (2, 8), (1.6, 0), (-2, 0)])
            wing.americasLine(ink.slope, 0.8, [(1, 3), (1.2, 8), (0, 15)])
        }
    }
#endif
