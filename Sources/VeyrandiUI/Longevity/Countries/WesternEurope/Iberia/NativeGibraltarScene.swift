#if os(iOS)
    import SwiftUI

    enum NativeGibraltarScene {
        static let rock: NativeCountryDrawing = { context, ink in
            mass(context, ink)
            woods(context, ink)
        }

        static func mass(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeShapes([
                (
                    ink.stone,
                    [
                        (100, 120), (108, 104), (112, 88), (113.6, 70), (116, 50), (118, 32), (122, 19), (127, 14),
                        (132, 17), (138, 23), (146, 24), (153, 30), (160, 31), (168, 40), (176, 43), (184, 54),
                        (192, 66), (200, 76), (208, 84), (214, 91), (220, 94), (220, 120),
                    ]
                ),
                (
                    ink.pale,
                    [
                        (100, 120), (108, 104), (112, 88), (113.6, 70), (116, 50), (118, 32), (122, 19), (127, 14),
                        (129, 28), (127, 44), (130, 58), (127, 74), (129, 90), (124, 120),
                    ]
                ),
                (
                    ink.slope,
                    [(127, 14), (132, 17), (138, 23), (136, 34), (138, 46), (133, 56), (130, 58), (127, 44), (129, 28)]
                ),
                (ink.pale, [(146, 24), (153, 30), (152, 40), (146, 46), (142, 36)]),
                (ink.pale, [(160, 31), (168, 40), (168, 50), (161, 52), (157, 42)]),
                (ink.slope, [(153, 30), (160, 31), (157, 42), (152, 40)]),
                (ink.slope, [(168, 40), (176, 43), (184, 54), (178, 58), (168, 50)]),
            ])
            for points: [(Double, Double)] in [
                [(119.6, 36), (118.4, 52), (117.6, 64)], [(123.4, 24), (122.4, 42), (121.6, 58)],
                [(119, 72), (118, 86), (115, 100)], [(124, 66), (123, 82), (121, 96)],
            ] {
                context.westernEuropeLine(ink.slope, 1, points)
            }
        }

        static func woods(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeShapes([
                (
                    ink.leaf,
                    [
                        (110, 106), (118, 98), (124, 100), (127, 86), (133, 74), (136, 60), (142, 52), (147, 54),
                        (153, 46), (158, 56), (164, 58), (170, 55), (179, 62), (186, 60), (194, 72), (203, 82),
                        (212, 92), (220, 96), (220, 120), (106, 120),
                    ]
                ),
                (
                    ink.westernEuropeForest,
                    [
                        (140, 120), (144, 104), (152, 92), (163, 84), (172, 86), (184, 82), (196, 90), (220, 100),
                        (220, 120),
                    ]
                ),
                (ink.westernEuropeForest, [(133, 74), (136, 60), (142, 52), (142, 64), (137, 78), (130, 88)]),
                (ink.stone, [(146, 72), (154, 66), (160, 69), (156, 77), (148, 79)]),
                (ink.slope, [(154, 66), (160, 69), (156, 77), (152, 78)]),
                (ink.stone, [(172, 74), (180, 71), (186, 76), (178, 80)]),
            ])
        }

        static let town: NativeCountryDrawing = { context, ink in
            castle(context, ink)
            houses(context, ink)
            point(context, ink)
        }

        static func castle(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let stone = ink.westernEuropeSand, shade = stone.mix(with: ink.mid, by: 0.4)
            context.westernEuropeShapes([
                (shade, [(120, 94), (120, 88), (128, 88), (128, 84), (140, 84), (140, 94)]),
                (stone, [(131, 90), (131, 72), (147, 72), (147, 90)]),
                (shade, [(141, 90), (141, 72), (147, 72), (147, 90)]),
            ])
            context.westernEuropeBattlement(CGRect(x: 130.4, y: 69, width: 17.2, height: 3.4), count: 4, stone)
            context.westernEuropeBattlement(CGRect(x: 120, y: 86, width: 8, height: 2.4), count: 3, shade)
            context.westernEuropeBars(ink.deep, [[135, 77, 1.8, 4.4], [143, 77, 1.4, 4.4]])
        }

        static func houses(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let rows: [(CGRect, Color)] = [
                (CGRect(x: 124, y: 93, width: 13, height: 14), ink.haze),
                (CGRect(x: 140, y: 91, width: 15, height: 16), ink.westernEuropeSand),
                (CGRect(x: 158, y: 94, width: 14, height: 14), ink.pale),
                (CGRect(x: 114, y: 104, width: 14, height: 13), ink.pale),
                (CGRect(x: 129, y: 101, width: 13, height: 16), ink.westernEuropeSand),
                (CGRect(x: 143, y: 104, width: 17, height: 13), ink.haze),
                (CGRect(x: 161, y: 100, width: 12, height: 17), ink.pale),
                (CGRect(x: 174, y: 105, width: 15, height: 12), ink.westernEuropeSand),
            ]
            for (index, row) in rows.enumerated() {
                let frame = row.0
                context.westernEuropeTower(frame, light: row.1, shade: row.1.mix(with: ink.mid, by: 0.32))
                if index % 3 == 1 {
                    context.westernEuropeBars(row.1, [[frame.minX - 0.8, frame.minY - 1.4, frame.width + 1.6, 1.8]])
                } else {
                    context.hip(frame, height: 3.8, index % 2 == 0 ? ink.roof : ink.westernEuropeBrick)
                }
                context.windows(
                    CGRect(x: frame.minX + 0.8, y: frame.minY + 1.4, width: frame.width - 1.6, height: 10),
                    columns: 4, rows: 2, ink.ridge)
            }
        }

        static func point(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeShapes([
                (ink.stone, [(188, 118), (194, 104), (204, 101), (220, 101), (220, 118)]),
                (ink.slope, [(204, 101), (220, 101), (220, 118), (200, 118), (206, 109)]),
                (ink.pale, [(204, 102), (205.4, 72), (212.6, 72), (214, 102)]),
                (ink.stone, [(209.6, 72), (212.6, 72), (214, 102), (210, 102)]),
                (ink.roof, [(204.6, 90), (205.1, 80), (212.9, 80), (213.4, 90)]),
                (ink.westernEuropeBrick, [(209.7, 80), (212.9, 80), (213.4, 90), (209.8, 90)]),
                (ink.deep, [(202.8, 70), (215.2, 70), (214, 72.4), (204, 72.4)]),
            ])
            context.westernEuropeBars(ink.pale, [[196, 97, 9, 6]])
            context.westernEuropeBars(ink.roof, [[195, 95, 11, 2.2]])
            context.westernEuropeBars(ink.accent, [[206, 64, 6, 6]])
            context.westernEuropeBars(ink.deep, [[208.6, 64, 0.8, 6], [205.2, 63, 7.6, 1.2], [198, 99, 1.8, 2.4]])
            context.dome(209, base: 63.2, width: 7, height: 4.4, ink.deep)
        }

        static let strait: NativeCountryDrawing = { context, ink in
            context.water(top: 114, from: 12, ink)
            context.westernEuropeBars(ink.pale, [[106, 112.6, 114, 1.4]])
            context.westernEuropeBars(ink.slope, [[106, 114, 114, 2.6]])
            context.westernEuropeWaves(
                ink.slope, [CGPoint(x: 116, y: 119), CGPoint(x: 150, y: 121), CGPoint(x: 188, y: 120)], width: 18)
            context.ground(ink)
        }
    }
#endif
