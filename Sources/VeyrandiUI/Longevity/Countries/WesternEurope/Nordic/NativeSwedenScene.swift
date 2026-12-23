#if os(iOS)
    import SwiftUI

    enum NativeSwedenScene {
        static let gate: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 148, y: 62), radius: 11, ink)
            context.westernEuropeShapes([
                (
                    ink.slope,
                    [
                        (54, 108), (68, 98), (80, 86), (90, 71), (98, 59), (103, 54), (121, 52), (126, 56), (131, 69),
                        (138, 81), (147, 88), (156, 88), (164, 80), (171, 66), (177, 51), (182, 42), (188, 39),
                        (211, 37),
                        (220, 41), (220, 108),
                    ]
                ),
                (
                    ink.mid,
                    [
                        (121, 52), (126, 56), (131, 69), (138, 81), (147, 88), (148, 108), (112, 108), (122, 90),
                        (114, 72),
                    ]
                ),
                (ink.mid, [(196, 38.4), (211, 37), (220, 41), (220, 108), (194, 108), (202, 84), (192, 62)]),
                (ink.pale, [(103, 54), (121, 52), (117, 57), (111, 56), (108, 62), (103, 61), (99, 66), (98, 59)]),
                (
                    ink.pale,
                    [
                        (182, 42), (188, 39), (211, 37), (204, 42), (199, 41), (196, 49), (191, 46), (186, 54),
                        (180, 52), (178, 49),
                    ]
                ),
                (ink.pale, [(90, 76), (95, 72), (93, 82), (88, 84)]),
                (ink.pale, [(174, 66), (179, 62), (176, 74), (171, 78)]),
                (ink.pale, [(206, 54), (209, 50), (212, 62), (209, 72)]),
            ])
            shore(context, ink)
        }

        static func shore(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeShapes([
                (
                    ink.westernEuropeMeadow,
                    [
                        (54, 108), (70, 100), (88, 96), (106, 99), (128, 94), (150, 92), (172, 95), (196, 91),
                        (220, 94),
                        (220, 108),
                    ]
                )
            ])
            context.westernEuropeShapes([
                (ink.mid, [(22, 132), (34, 105), (220, 105), (220, 132)]),
                (ink.slope, [(48, 108), (84, 107), (120, 108), (90, 109.4)]),
            ])
            context.westernEuropeWaves(ink.pale, [CGPoint(x: 44, y: 112), CGPoint(x: 96, y: 112.6)], width: 14)
        }

        static let cottage: NativeCountryDrawing = { context, ink in
            birch(context, ink, CGPoint(x: 150, y: 120), height: 38)
            birch(context, ink, CGPoint(x: 210, y: 121), height: 46)
            annex(context, ink)
            house(context, ink)
            porch(context, ink)
            context.westernEuropeShapes([
                (
                    ink.leaf,
                    [
                        (26, 132), (44, 122), (74, 117), (110, 117), (140, 118), (180, 118.6), (220, 117), (220, 132),
                    ]
                ),
                (ink.westernEuropeMeadow, [(44, 122), (74, 117), (110, 117), (140, 118), (110, 121), (70, 121.6)]),
            ])
        }

        static func birch(_ context: GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, height: Double) {
            for (lean, reach) in [(-3.0, 0.8), (0.6, 1.0), (4.4, 0.74)] {
                context.westernEuropeLine(
                    ink.haze, 1.7, [(foot.x + lean * 0.3, foot.y), (foot.x + lean, foot.y - height * reach * 0.8)])
                for part in [0.16, 0.3, 0.46] {
                    context.westernEuropeBars(
                        ink.deep,
                        [[foot.x + lean * (0.3 + part * 0.7) - 0.8, foot.y - height * part * reach, 1.5, 0.9]])
                }
            }
            for (color, lobes) in [
                (ink.westernEuropeForest, [(0.14, 0.56, 0.15), (0.2, 0.74, 0.14), (0.04, 0.9, 0.12)]),
                (ink.leaf, [(-0.14, 0.58, 0.13), (0.02, 0.68, 0.17), (-0.04, 0.86, 0.13)]),
            ] {
                for (side, rise, size) in lobes {
                    context.disc(CGPoint(x: foot.x + side * height, y: foot.y - rise * height), size * height, color)
                }
            }
        }
    }
#endif
