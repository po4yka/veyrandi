#if os(iOS)
    import SwiftUI

    enum NativeCapeVerdeScene {
        static let volcano: NativeCountryDrawing = { context, ink in
            context.westAfricaShape(ink.slope, [(182, 120), (192, 74), (200, 58), (210, 53), (220, 48), (220, 120)])
            context.westAfricaBoxes(ink.stone, [.westAfrica(200, 62, 20, 2), .westAfrica(196, 72, 24, 2)])
            context.westAfricaShape(
                ink.mid,
                [
                    (44, 130), (64, 113), (84, 95), (104, 75), (122, 55), (136, 37), (146, 24), (150, 21), (154, 23),
                    (159, 22),
                    (164, 25), (174, 38), (188, 56), (206, 77), (220, 92), (220, 130),
                ])
            context.westAfricaShape(
                ink.ridge,
                [
                    (154, 23), (159, 22), (164, 25), (174, 38), (188, 56), (206, 77), (220, 92), (220, 130), (172, 130),
                    (164, 84), (158, 48),
                ])
            context.westAfricaShape(
                ink.deep, [(147, 23.4), (150, 21), (154, 23), (159, 22), (163, 24.4), (157, 26.6), (152, 26)])
            for (top, foot, width) in [(147.0, 122.0, 5.0), (149.6, 134, 5), (152.4, 145, 5)] {
                context.westAfricaCurve(
                    ink.slope,
                    [
                        (top, 28), ((top + foot) / 2 + 2, 44), (foot, 66), (foot - 2, 78), (foot + width, 66),
                        ((top + foot) / 2 + 5, 46),
                    ])
            }
            for (top, foot, width) in [(158.6, 172.0, 4.0), (161, 186, 4), (156.6, 162, 4)] {
                context.westAfricaCurve(
                    ink.deep,
                    [
                        (top, 28), ((top + foot) / 2, 46), (foot, 68), (foot + 4, 84), (foot + width, 66),
                        ((top + foot) / 2 + 3, 44),
                    ])
            }
            context.westAfricaShape(
                ink.deep, [(82, 112), (92, 98), (101, 87), (105, 85), (109, 88), (118, 99), (130, 112)])
            context.westAfricaShape(ink.roof, [(101, 87), (105, 85), (109, 88), (105, 90)])
            context.westAfricaShape(ink.ridge, [(84, 112), (93, 99), (101, 88.6), (104, 90), (100, 112)])
        }

        static let town: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaMeadow, [(36, 134), (60, 121), (88, 113), (120, 108), (160, 103), (226, 97), (226, 134)])
            context.westAfricaFoliage(ink, [(92, 111, 5), (101, 108, 5.6), (149, 98, 6), (178, 94, 6)])
            context.westAfricaPalm(106, base: 114, height: 40, lean: -4, ink)
            sobrado(
                context, ink, .westAfrica(180, 74, 40, 40), wall: (ink.westAfricaSand, ink.westAfricaSandShade), bays: 4
            )
            sobrado(context, ink, .westAfrica(116, 88, 28, 30), wall: (ink.westAfricaClay, ink.roof), bays: 3)
            sobrado(context, ink, .westAfrica(146, 80, 36, 38), wall: (ink.pale, ink.stone), bays: 4)
        }

        private static func sobrado(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect, wall: (Color, Color), bays: Int
        ) {
            let left = frame.minX, top = frame.minY, width = frame.width, floor = top + frame.height * 0.52
            context.westAfricaBox(wall.0, left, top, width, frame.height)
            context.westAfricaBox(wall.1, frame.maxX - width * 0.2, top, width * 0.2, frame.height)
            context.westAfricaBox(ink.slope, left, frame.maxY - 3, width, 3)
            let step = (width - 3) / Double(bays), high = frame.height * 0.32
            for bay in 0..<bays {
                let edge = left + 2.4 + Double(bay) * step + (step - 6) / 2
                context.westAfricaBoxes(ink.leaf, [.westAfrica(edge - 1.6, floor - high, 7.2, high)])
                context.westAfricaBox(ink.deep, edge, floor - high + 0.8, 4, high)
                let door = bay == bays / 2
                context.westAfricaBox(
                    door ? ink.westAfricaThatchShade : ink.deep, edge - 0.4, floor + 5, 4.8,
                    door ? frame.maxY - floor - 5 : high * 0.8)
                context.westAfricaBox(ink.pale, edge - 1.2, floor + 3.8, 6.4, 1.2)
            }
            context.westAfricaBox(ink.westAfricaThatchShade, left - 1.6, floor, width + 1.6, 1.8)
            context.westAfricaBox(ink.westAfricaThatch, left - 1.6, floor - 5.6, width + 1.6, 1)
            context.westAfricaBoxes(
                ink.westAfricaThatch,
                (0..<(bays * 3)).map {
                    .westAfrica(left - 1 + Double($0) * (width / Double(bays * 3)), floor - 5, 0.8, 5)
                })
            context.westAfricaShape(
                ink.roof,
                [(left - 3, top + 1), (left + 5, top - 9), (frame.maxX - 5, top - 9), (frame.maxX + 3, top + 1)])
            context.westAfricaShape(
                ink.westAfricaClayShade,
                [
                    (frame.maxX - width * 0.24, top + 1), (frame.maxX - width * 0.3, top - 9),
                    (frame.maxX - 5, top - 9), (frame.maxX + 3, top + 1),
                ])
            context.westAfricaBoxes(
                ink.westAfricaClay,
                [.westAfrica(left + 5, top - 9.6, width - 10, 1.4), .westAfrica(left + 1, top - 3.4, width * 0.6, 0.8)])
        }

        static let sea: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(ink.mid, [(96, 126), (120, 119.4), (160, 118), (226, 116), (226, 130), (120, 130)])
            context.westAfricaBoxes(
                ink.slope,
                [.westAfrica(150, 121, 18, 1), .westAfrica(190, 119.6, 20, 1), .westAfrica(176, 123.4, 12, 1)])
            context.westAfricaCurve(
                ink.pale,
                [(26, 135), (56, 124.4), (90, 122.4), (120, 125.4), (150, 124.6), (184, 126.4), (226, 124), (226, 136)])
            context.westAfricaCurve(
                ink.westAfricaSandShade,
                [(22, 135), (52, 126), (88, 124), (120, 127.2), (150, 126.4), (184, 128.2), (226, 126), (226, 136)])
            context.westAfricaCurve(
                ink.ridge, [(196, 133), (199, 122), (207, 117), (216, 118), (226, 115), (226, 133)])
            context.westAfricaCurve(ink.slope, [(200, 123), (207, 118), (214, 119.4), (208, 122.6)])
            context.ground(ink)
        }

        static let turtle: NativeCountryTravel = { context, ink, travel in
            let turtle = context.westAfricaLocal(6 + 60 * travel, 129, scale: 1.24)
            let skin = ink.westAfricaThatch, dark = ink.westAfricaThatchShade, row = sin(travel * 10 * .pi)
            turtle.westAfricaCurve(
                dark,
                [
                    (25, -5), (31 - row * 3, -5), (38 - row * 6, -3), (41 - row * 7, -0.6), (34 - row * 5, -1),
                    (26, -2.6),
                ])
            turtle.westAfricaCurve(dark, [(5, -4), (1, -3), (-3.6 - row, -0.6), (1, -0.4), (7, -2)])
            turtle.westAfricaCurve(
                skin,
                [
                    (27, -7), (31, -8.6), (34, -11), (38, -11.6), (41.4, -9.4), (42.4, -6.6), (39, -5.6), (33, -5),
                    (28, -4),
                ])
            turtle.westAfricaCurve(dark, [(35, -10.8), (38.6, -11.4), (41, -9.4), (38, -9)])
            turtle.westAfricaLine(dark, 0.7, [(39, -7), (42, -7)])
            turtle.westAfricaDots(ink.ground, [(39, -8.4, 0.8)])
            turtle.westAfricaCurve(
                ink.westAfricaSand, [(2, -4), (14, -3.6), (29, -4.6), (27, -1.6), (15, -1), (5, -1.8)])
            turtle.westAfricaCurve(
                ink.westAfricaClayShade,
                [
                    (-1.6, -3.4), (3, -7.6), (9, -10.6), (16, -12), (23, -11), (28.6, -7.8), (30, -4.6), (26, -3),
                    (14, -2.6), (4, -2.8),
                ])
            turtleScutes(turtle, ink)
            turtle.westAfricaCurve(
                skin,
                [
                    (22, -5.4), (27, -5), (26 + row * 4, -3), (22 + row * 8, -0.8), (15 + row * 11, 0.2),
                    (17 + row * 8, -1.6),
                    (20 + row * 3, -3.4),
                ])
            turtle.westAfricaDots(dark, [(24.4 + row * 2, -3.6, 0.8), (22 + row * 5, -2, 0.7)])
            turtle.westAfricaCurve(skin, [(7, -3.6), (3 + row, -2.6), (-1.6 + row * 2, 0), (4 + row, 0), (9, -2)])
        }

        private static func turtleScutes(_ turtle: GraphicsContext, _ ink: NativeCountryInk) {
            for scute in [
                [(3.4, -6.6), (7.4, -9), (8.6, -5.6), (4.4, -4.8)], [(8.8, -9.6), (14, -11), (15, -6), (9.8, -5.6)],
                [(15.4, -11.2), (21, -10.6), (21.6, -6), (16.2, -6)],
                [(22.4, -10.2), (27, -7.6), (27.4, -5.4), (22.8, -5.8)],
            ] { turtle.westAfricaShape(ink.roof, scute) }
            turtle.westAfricaBoxes(
                ink.westAfricaClay, (0..<7).map { .westAfrica(3 + Double($0) * 3.6, -4.4, 2.6, 1.1) })
        }
    }
#endif
