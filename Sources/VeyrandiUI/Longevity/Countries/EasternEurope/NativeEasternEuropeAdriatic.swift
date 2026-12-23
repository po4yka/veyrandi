#if os(iOS)
    import SwiftUI

    enum NativeAlbaniaScene {
        static let hill: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.shape(
                ink.slope,
                [
                    (48, 118), (86, 62), (98, 64), (122, 26), (134, 32), (156, 8), (184, 34), (196, 32), (220, 48),
                    (220, 132),
                ])
            brush.shape(
                ink.pale,
                [(142, 22.8), (156, 8), (172, 22.8), (166, 21), (161, 26), (155, 20), (148, 25)])
            brush.shape(ink.pale, [(115, 37), (122, 26), (134, 32), (129, 37), (124, 33), (119, 39)])
            brush.land(ink.ridge, [(22, 131), (62, 112), (92, 74), (128, 52), (176, 42), (220, 46)])
            brush.shape(ink.stone, [(132, 40), (220, 32), (220, 50), (132, 54)])
            brush.merlons(ink.stone, 132, 39, 50, count: 6)
            brush.merlons(ink.stone, 186, 34, 34, count: 4)
            for left in [128.0, 176.0] {
                brush.block(ink.pale, left, 30, 12, 24)
                brush.merlons(ink.pale, left, 30, 12, count: 3)
                brush.box(ink.deep, left + 4, 38, 2, 5)
            }
        }

        static let houses: NativeCountryDrawing = { context, ink in
            for (center, base, height) in [(95.0, 92.0, 22.0), (152.0, 74.0, 20.0), (106.0, 108.0, 24.0)] {
                context.cypress(center, base: base, height: height, ink)
            }
            for (left, base) in [(112.0, 70.0), (156.0, 66.0), (188.0, 64.0)] {
                house(context, ink, CGRect(x: left, y: base - 13, width: 28, height: 22))
            }
            for (left, base) in [(98.0, 88.0), (132.0, 84.0), (170.0, 83.0), (204.0, 82.0)] {
                house(context, ink, CGRect(x: left, y: base - 14, width: 31, height: 26))
            }
            for (left, base) in [(74.0, 107.0), (112.0, 105.0), (150.0, 104.0), (188.0, 104.0)] {
                house(context, ink, CGRect(x: left, y: base - 15, width: 33, height: 28))
            }
        }

        static let bridge: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            for center in [70.0, 78, 109, 147, 185, 193] { context.tree(center, base: 114, height: 17, ink) }
            brush.shape(ink.stone, [(24, 132), (46, 110), (220, 110), (220, 132)])
            brush.shape(ink.pale, [(43, 112.4), (47, 108.4), (220, 108.4), (220, 112.4)])
            for index in 0..<6 {
                let center = 68 + Double(index) * 29
                brush.shape(
                    ink.mid,
                    [(center - 10.5, 132)]
                        + NativeEasternEuropeBrush.arc(
                            CGPoint(x: center, y: 126), CGSize(width: 10.5, height: 9.5), from: 180, to: 0)
                        + [(center + 10.5, 132)])
                brush.shape(ink.pale, [(center + 11.4, 129), (center + 14.5, 117), (center + 17.6, 129)])
            }
            context.ground(ink)
        }

        private static func house(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect) {
            context.wall(frame, ink)
            context.hip(frame, height: 5, ink.roof)
            let count = Int(frame.width / 6), step = (frame.width - 3) / Double(count)
            for index in 0..<count {
                let left = frame.minX + 1.5 + (Double(index) + 0.17) * step
                context.fill(.box(left, frame.minY + 2.4, step * 0.66, 7.6), with: .color(ink.deep))
            }
        }

        static func van(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let brush = NativeEasternEuropeBrush(context, ink).moved(48 + 94 * travel, 108.6)
            brush.shape(ink.accent, [(0, -14), (19, -14), (23, -8), (28, -6.6), (28, -1.6), (0, -1.6)])
            brush.box(ink.pale, 0, -5.6, 28, 1.4)
            brush.shape(ink.deep, [(16.6, -12), (18.4, -12), (21, -8), (16.6, -8)])
            for left in [2.0, 9.0] { brush.box(ink.deep, left, -12, 5.4, 4) }
            for left in [3.6, 20.0] {
                brush.oval(ink.deep, left, -4.4, 4.8, 4.8)
                brush.oval(ink.pale, left + 1.5, -2.9, 1.8, 1.8)
            }
        }
    }

    enum NativeBosniaScene {
        static let hills: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.land(ink.slope, [(44, 131), (74, 84), (104, 62), (142, 24), (168, 20), (196, 42), (220, 50)])
            brush.land(
                ink.mid, [(96, 131), (128, 92), (160, 62), (184, 50), (220, 58)])
            brush.block(ink.pale, 205, 34, 4.4, 60)
            brush.box(ink.pale, 203.4, 46, 7.6, 2)
            brush.cone(ink.mid.mix(with: ink.deep, by: 0.4), 207.2, 34, 6, 13)
            for (left, top, width) in [
                (186.0, 72.0, 20.0), (204.0, 80.0, 22.0), (90.0, 84.0, 18.0), (134.0, 84.0, 18.0),
            ] {
                let frame = CGRect(x: left, y: top, width: width, height: 132 - top)
                context.wall(frame, ink)
                context.gable(frame, height: 8, ink.roof)
                context.windows(
                    CGRect(x: left + 2, y: top + 3, width: width - 4, height: 8), columns: 3, rows: 1, ink.deep)
            }
            for center in [112.0, 122, 156] { context.tree(center, base: 112, height: 24, ink) }
        }

        static let bridge: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            context.water(top: 108, from: 34, ink)
            let under = NativeEasternEuropeBrush.arc(
                CGPoint(x: 125, y: 110), CGSize(width: 45, height: 46), from: 0, to: 180)
            let over = NativeEasternEuropeBrush.arc(
                CGPoint(x: 120, y: 110), CGSize(width: 45, height: 46), from: 0, to: 180)
            brush.shape(ink.ridge, [(178, 78), (178, 114)] + under + [(62, 114), (62, 78), (120, 56)])
            brush.shape(ink.pale, [(180, 78), (180, 114)] + over + [(60, 114), (60, 78), (117, 55), (123, 55)])
            brush.line(ink.stone, 3, over)
            brush.line(ink.stone, 2.4, [(60, 79), (117, 56), (123, 56), (180, 79)])
            for (left, top, width) in [(52.0, 48.0, 18.0), (170.0, 40.0, 21.0)] {
                context.wall(CGRect(x: left, y: top, width: width, height: 114 - top), ink)
                brush.cone(ink.roof, left + width / 2, top, width + 5, 11)
                for level in [8.0, 22.0] {
                    brush.box(ink.deep, left + width * 0.3, top + level, 2.6, 5)
                    brush.box(ink.deep, left + width * 0.66, top + level, 2.2, 5)
                }
            }
        }

        static let banks: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.shape(
                ink.ridge,
                [(24, 132), (36, 112), (44, 108), (50, 98), (68, 96), (74, 104), (82, 110), (90, 124), (96, 132)])
            brush.shape(
                ink.mid.mix(with: ink.deep, by: 0.3),
                [(50, 98), (68, 96), (74, 104), (64, 110), (56, 106), (48, 112), (44, 108)])
            brush.shape(
                ink.ridge,
                [(148, 132), (156, 120), (164, 106), (172, 98), (194, 94), (206, 98), (220, 94), (220, 132)])
            brush.shape(
                ink.mid.mix(with: ink.deep, by: 0.3),
                [(172, 98), (194, 94), (206, 98), (198, 106), (184, 104), (174, 112), (164, 106)])
            for (center, base, height) in [(45.0, 112.0, 20.0), (202.0, 108.0, 26.0), (214.0, 112.0, 32.0)] {
                context.tree(center, base: base, height: height, ink)
            }
            context.ground(ink)
        }

        static func boat(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let brush = NativeEasternEuropeBrush(context, ink).moved(82 + 36 * travel, 126)
            brush.blob(ink.accent, [(-3, -7), (-1, -6), (28, -6), (33, -8.6), (29, 0), (24, 0), (4, 0), (0, -1)])
            brush.box(ink.pale, 3, -15.4, 21, 2.2)
            for left in [4.0, 13.0, 22.0] { brush.box(ink.deep, left, -13.4, 0.9, 8) }
        }
    }
#endif
