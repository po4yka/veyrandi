#if os(iOS)
    import SwiftUI

    enum NativeBeninScene {
        static let lake: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 104, y: 42), radius: 14, ink)
            context.westAfricaFoliage(ink, [(160, 99, 6), (171, 98, 7), (183, 99, 6), (204, 97, 7), (216, 96, 8)])
            context.westAfricaPalm(172, base: 104, height: 62, lean: 5, ink)
            for (left, top, width) in [(82.0, 82.0, 22.0), (106, 86, 17)] {
                context.westAfricaBoxes(
                    ink.ridge, (0..<4).map { .westAfrica(left + 2 + Double($0) * (width - 5.4) / 3, top + 17, 1.4, 12) }
                )
                context.westAfricaBox(ink.slope, left + 1, top + 6, width - 2, 11)
                context.westAfricaBox(ink.mid, left + width * 0.66, top + 6, width * 0.34 - 1, 11)
                context.westAfricaBox(ink.deep, left + width * 0.3, top + 9, 3.4, 8)
                context.westAfricaBox(ink.ridge, left - 1, top + 16.4, width + 2, 1.6)
                context.westAfricaShape(
                    ink.westAfricaThatch,
                    [
                        (left - 3, top + 7.4), (left + 4, top - 4), (left + width - 4, top - 4),
                        (left + width + 3, top + 7.4),
                    ])
                context.westAfricaShape(
                    ink.westAfricaThatchShade,
                    [
                        (left + width * 0.62, top + 7.4), (left + width * 0.6, top - 4), (left + width - 4, top - 4),
                        (left + width + 3, top + 7.4),
                    ])
            }
            context.westAfricaCurve(
                ink.mid, [(30, 134), (46, 118), (64, 110), (90, 107), (140, 106), (226, 105), (226, 136)])
            context.westAfricaBoxes(
                ink.slope,
                [
                    .westAfrica(74, 113, 18, 1), .westAfrica(98, 116, 12, 1), .westAfrica(116, 111.4, 14, 1),
                    .westAfrica(182, 110, 20, 1), .westAfrica(66, 122, 12, 1),
                ])
        }

        static let village: NativeCountryDrawing = { context, ink in
            stilts(context, ink, .westAfrica(130, 92, 44, 30))
            stilts(context, ink, .westAfrica(180, 90, 44, 32))
            hut(context, ink, .westAfrica(133, 66, 38, 26), ridge: 42)
            hut(context, ink, .westAfrica(184, 64, 40, 26), ridge: 36)
            context.westAfricaBox(ink.westAfricaThatchShade, 172, 91.4, 10, 1.8)
            for rail in [126.0, 131] {
                context.westAfricaLine(ink.westAfricaThatchShade, 1.3, [(rail, 92), (rail - 5, 118)])
            }
            context.westAfricaBoxes(
                ink.westAfricaThatchShade,
                (0..<5).map { .westAfrica(125 - Double($0) * 0.96, 96 + Double($0) * 4.6, 5.4, 1.2) })
            for (left, top, color) in [(138.0, 83.4, ink.roof), (142.6, 85, ink.accent)] {
                context.westAfricaCurve(
                    color,
                    [(left, 92), (left - 0.8, top + 4), (left + 1.6, top), (left + 4, top + 4), (left + 3.4, 92)])
            }
        }

        private static func stilts(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect) {
            for index in 0..<6 {
                let left = frame.minX + 1.4 + Double(index) * (frame.width - 4.4) / 5
                context.westAfricaBox(ink.ridge, left + 2.4, frame.minY + 2, 1.3, frame.height - 5)
                context.westAfricaBox(ink.westAfricaThatchShade, left, frame.minY + 2, 1.9, frame.height)
                context.westAfricaBox(ink.slope, left - 1.4, frame.maxY + 1, 4.8, 0.9)
            }
            context.westAfricaLine(
                ink.westAfricaThatchShade, 1,
                [(frame.minX + 2, frame.minY + 14), (frame.midX, frame.minY + 5), (frame.maxX - 3, frame.minY + 14)])
            context.westAfricaBox(ink.westAfricaThatch, frame.minX - 2, frame.minY, frame.width + 4, 2.2)
            context.westAfricaBox(ink.westAfricaThatchShade, frame.minX - 2, frame.minY + 2, frame.width + 4, 1.2)
        }

        private static func hut(_ context: GraphicsContext, _ ink: NativeCountryInk, _ wall: CGRect, ridge: Double) {
            let left = wall.minX, right = wall.maxX, corner = left + wall.width * 0.7
            context.westAfricaBox(ink.westAfricaSand, left, wall.minY, wall.width * 0.7, wall.height)
            context.westAfricaBox(ink.westAfricaSandShade, corner, wall.minY, right - corner, wall.height)
            context.westAfricaBoxes(
                ink.westAfricaSandShade,
                (0..<6).map { .westAfrica(left + 3.4 + Double($0) * 4, wall.minY, 0.8, wall.height) })
            context.westAfricaBoxes(
                ink.westAfricaThatch,
                (0..<2).map { .westAfrica(corner + 3.6 + Double($0) * 4, wall.minY, 0.8, wall.height) })
            context.westAfricaBox(ink.westAfricaThatchShade, left + 13, wall.minY + 8, 9, wall.height - 8)
            context.westAfricaBox(ink.ground, left + 14.2, wall.minY + 9.2, 6.6, wall.height - 9.2)
            context.westAfricaBox(ink.leaf, left + 4, wall.minY + 11, 5.4, 6.4)
            context.westAfricaBox(ink.westAfricaForest, left + 6.3, wall.minY + 11, 0.9, 6.4)
            context.westAfricaBox(ink.deep, corner + 3.4, wall.minY + 11, 4.4, 6)
            let eave = wall.minY + 4.4
            context.westAfricaTeeth(
                ink.westAfricaThatch, .westAfrica(left - 5, eave - 0.6, corner - left + 5, 3), count: 13, raised: false)
            context.westAfricaTeeth(
                ink.westAfricaThatchShade, .westAfrica(corner, eave - 0.6, right - corner + 5, 3), count: 7,
                raised: false)
            context.westAfricaShape(
                ink.westAfricaThatchShade,
                [(corner, eave), (corner - 6, ridge), (right - 9, ridge), (right - 3, eave - 11), (right + 5.4, eave)])
            context.westAfricaShape(
                ink.westAfricaThatch,
                [
                    (left - 5.4, eave), (left + 3, eave - 11), (left + 9, ridge), (corner - 6, ridge),
                    (corner + 0.4, eave),
                ])
            for row in 1..<4 {
                let line = ridge + Double(row) * (eave - ridge) / 4
                context.westAfricaLine(
                    ink.westAfricaThatchShade, 0.8,
                    [
                        (left + 8 - Double(row) * 2.4, line), (left + 14, line + 1.2),
                        (corner - 7 + Double(row) * 1.6, line),
                    ])
            }
            context.westAfricaBox(ink.westAfricaThatchShade, left + 7.6, ridge - 2, right - left - 15.6, 2.8)
        }

        static let shallows: NativeCountryDrawing = { context, ink in
            for (left, base) in [(150.0, 128.0), (164, 126.6), (204, 127.4), (216, 128.4)] {
                let mat = context.westAfricaLocal(left, base)
                mat.westAfricaOval(ink.westAfricaForest, -9, -3.6, 18, 5)
                mat.westAfricaDots(ink.leaf, [(-6, -3, 2.2), (-2, -4.4, 2.4), (2.4, -3.4, 2.2), (6, -2.8, 2)])
                mat.westAfricaShape(ink.slope, [(-1.4, -5), (0.4, -10.4), (2, -5)])
            }
            for (left, height) in [(178.0, 16.0), (182, 21), (186, 17), (190, 22), (194, 15)] {
                context.westAfricaLine(
                    ink.westAfricaThatchShade, 1.2,
                    [(left, 131), (left + 1, 130 - height * 0.5), (left + 2.6, 130 - height)])
            }
            context.ground(ink)
        }

        static let pirogue: NativeCountryTravel = { context, ink, travel in
            let boat = context.westAfricaLocal(4 + 62 * travel, 127.6 + sin(travel * 6 * .pi) * 0.5)
            let puff = sin(travel * 4 * .pi) * 0.9
            boat.westAfricaBoxes(
                ink.pale, [.westAfrica(-3, -1.2, 9, 1), .westAfrica(1, 0.6, 42, 1), .westAfrica(44, -0.8, 6, 1)])
            boat.westAfricaLine(ink.westAfricaThatchShade, 1.4, [(23, -4), (24.4, -22), (25, -38)])
            boat.westAfricaLine(ink.westAfricaThatchShade, 1.2, [(23, -10), (14, -26), (5, -41)])
            boat.westAfricaCurve(
                ink.pale,
                [(22.6, -9), (24.6, -22), (24.6, -36), (14, -40), (5.4, -40), (9 - puff, -28), (14 - puff, -17)])
            boat.westAfricaShape(ink.stone, [(17, -13.4), (22.8, -9), (24, -20), (12.4 - puff, -21)])
            boat.westAfricaShape(ink.accent, [(15, -29), (24.8, -28), (24.6, -36), (15, -39)])
            boat.westAfricaShape(ink.roof, [(9.8 - puff, -28.4), (15, -29), (15, -21), (12.6 - puff, -21)])
            boat.westAfricaLine(ink.stone, 0.8, [(24.6, -28), (17, -28.8), (9.6 - puff, -28.4)])
            boat.westAfricaDots(ink.westAfricaThatch, [(30, -6, 3), (35, -5.8, 2.6)])
            boat.westAfricaDots(ink.leaf, [(32.6, -7.4, 2.2)])
            boat.westAfricaCurve(
                ink.deep,
                [(-1, -9), (6, -5.4), (22, -4.6), (38, -5.4), (47, -10), (43, -2), (34, 0.6), (12, 0.6), (3, -2)])
            boat.westAfricaCurve(
                ink.westAfricaThatchShade,
                [(0, -8.4), (7, -5), (22, -4.2), (38, -5), (46, -9.2), (40, -3.4), (22, -2.6), (6, -3.2)])
        }
    }
#endif
