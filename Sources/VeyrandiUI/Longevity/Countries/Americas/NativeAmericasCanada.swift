#if os(iOS)
    import SwiftUI

    enum NativeCanadaScene {
        static let chateau: NativeCountryDrawing = { context, ink in
            context.americasLand(ink.slope, [(24, 132), (44, 112), (62, 102), (82, 98), (108, 96)])
            tower(&context, ink)
            wing(&context, ink, frame: CGRect(x: 110, y: 62, width: 36, height: 30), dormers: 4)
            wing(&context, ink, frame: CGRect(x: 172, y: 58, width: 52, height: 34), dormers: 5)
            for (center, top, width) in [
                (109.0, 58.0, 11.0), (143.0, 50.0, 9.0), (175.0, 48.0, 10.0), (212.0, 50.0, 12.0),
            ] {
                turret(&context, ink, center: center, top: top, width: width)
            }
        }

        private static func tower(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            context.americasBox(ink.americasSand, 142, 38, 34, 54)
            context.americasBox(ink.americasSandShade, 164, 38, 12, 54)
            context.windows(CGRect(x: 147, y: 46, width: 15, height: 40), columns: 3, rows: 6, ink.ridge)
            context.windows(CGRect(x: 166, y: 46, width: 8, height: 40), columns: 2, rows: 6, ink.deep)
            context.americasBox(ink.pale, 140.6, 38.6, 36.8, 2)
            context.americasBox(ink.pale, 142, 66, 34, 1.4)
            context.americasShape(ink.leaf, [(139.4, 39), (146, 22), (150, 10), (168, 10), (172, 22), (178.6, 39)])
            context.americasShape(ink.americasLeafShade, [(163, 39), (162, 10), (168, 10), (172, 22), (178.6, 39)])
            context.americasBox(ink.americasLeafLight, 149, 8.6, 20, 2)
            for left in [150.0, 167.0] { context.americasLine(ink.ridge, 0.9, [(left, 9), (left, 4.4)]) }
            for (left, base) in [
                (144.0, 38.6), (152.0, 38.6), (166.0, 38.6), (148.6, 27.0), (156.0, 27.0), (165.6, 27.0),
            ] {
                dormer(&context, ink, left: left, base: base)
            }
            for (left, top) in [(141.0, 20.0), (173.0, 20.0)] {
                context.americasBox(ink.americasSandShade, left, top, 4, 18)
                context.americasBox(ink.pale, left - 0.6, top, 5.2, 1.4)
            }
        }

        private static func dormer(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, left: Double, base: Double
        ) {
            context.americasBox(ink.pale, left, base - 6, 5, 6)
            context.americasBox(ink.deep, left + 1.3, base - 4.8, 2.4, 4)
            context.americasShape(
                ink.americasLeafLight, [(left - 1, base - 5.6), (left + 2.5, base - 11), (left + 6, base - 5.6)])
        }

        private static func wing(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, frame: CGRect, dormers: Int
        ) {
            let left = frame.minX, top = frame.minY, width = frame.width
            context.americasBox(ink.americasSand, left, top, width, frame.height)
            context.americasShape(
                ink.leaf,
                [
                    (left - 1, top + 0.6), (left + 6, top - 17), (left + width - 6, top - 17),
                    (left + width + 1, top + 0.6),
                ])
            context.americasShape(
                ink.americasLeafShade,
                [
                    (left + width * 0.72, top + 0.6), (left + width * 0.7, top - 17), (left + width - 6, top - 17),
                    (left + width + 1, top + 0.6),
                ])
            context.americasBox(ink.americasLeafLight, left + 5, top - 18, width - 10, 1.6)
            context.americasBox(ink.pale, left - 1, top, width + 2, 1.8)
            context.windows(
                CGRect(x: left + 3, y: top + 3.6, width: width - 6, height: frame.height - 9), columns: Int(width / 6),
                rows: 3,
                ink.ridge)
            context.americasBox(ink.stone, left, frame.maxY - 5, width, 5)
            for index in 0..<dormers {
                dormer(&context, ink, left: left + 4 + Double(index) * (width - 9) / Double(dormers), base: top)
            }
        }

        private static func turret(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, center: Double, top: Double, width: Double
        ) {
            let half = width / 2
            context.americasBox(ink.americasSand, center - half, top, width, 92 - top)
            context.americasBox(ink.americasSandShade, center + half * 0.3, top, half * 0.7, 92 - top)
            context.americasShape(
                ink.leaf,
                [
                    (center - half - 1.4, top + 0.6), (center - half * 0.5, top - 9), (center, top - 20),
                    (center + half * 0.5, top - 9), (center + half + 1.4, top + 0.6),
                ])
            context.americasShape(
                ink.americasLeafShade,
                [
                    (center + half * 0.24, top + 0.6), (center, top - 20), (center + half * 0.5, top - 9),
                    (center + half + 1.4, top + 0.6),
                ])
            context.americasBox(ink.pale, center - half - 0.8, top, width + 1.6, 1.8)
            for row in 0..<4 {
                context.americasPill(ink.deep, center - half * 0.56, top + 5 + Double(row) * 8.4, half * 0.6, 4.6)
            }
            context.americasBox(ink.stone, center - half, 87, width, 5)
        }

        static let cape: NativeCountryDrawing = { context, ink in
            context.americasShape(
                ink.mid,
                [(40, 132), (58, 116), (72, 112), (84, 102), (94, 99), (102, 91), (222, 91), (222, 132)])
            for face: NativeAmericasPoints in [
                [(84, 102), (94, 99), (98, 112), (90, 124), (80, 118)],
                [(120, 95), (134, 95), (138, 110), (126, 116), (116, 106)],
                [(160, 95), (180, 95), (178, 108), (166, 112)], [(202, 95), (222, 95), (222, 112), (208, 108)],
            ] { context.americasShape(ink.ridge, face) }
            context.americasShape(ink.slope, [(102, 95), (114, 95), (112, 108), (104, 114), (100, 104)])
            context.americasBox(ink.stone, 100, 91, 122, 4.4)
            context.americasBox(ink.pale, 99, 90.4, 123, 1.4)
            for post in stride(from: 101.0, to: 222, by: 5) { context.americasBox(ink.ridge, post, 86.8, 0.9, 3.8) }
            context.americasBox(ink.ridge, 100.6, 86.2, 122, 0.9)
            kiosk(&context, ink, center: 126)
            context.americasFoliage(
                ink.accent, ink.americasWood,
                [(66, 110, 13), (78, 105, 15), (90, 102, 15), (142, 101, 16), (178, 100, 16)], floor: 128)
            context.americasFoliage(
                ink.roof, ink.americasSandShade, [(100, 104, 14), (154, 102, 14), (190, 99, 15), (204, 100, 15)],
                floor: 128)
        }

        private static func kiosk(_ context: inout GraphicsContext, _ ink: NativeCountryInk, center: Double) {
            for offset in [-6.0, -2.4, 1.4, 5.0] { context.americasBox(ink.pale, center + offset, 82, 1.2, 9) }
            context.americasShape(
                ink.leaf, [(center - 9, 82.6), (center - 4, 78), (center, 73), (center + 4, 78), (center + 9, 82.6)])
            context.americasShape(
                ink.americasLeafShade, [(center + 1.6, 82.6), (center, 73), (center + 4, 78), (center + 9, 82.6)])
            context.americasBox(ink.pale, center - 0.6, 70, 1.2, 3.4)
        }

        static let lowerTown: NativeCountryDrawing = { context, ink in
            context.americasLand(ink.ridge, [(28, 132), (52, 126.6), (90, 125.4), (222, 125.4)])
            context.americasConifer(ink, 68, base: 128, height: 26)
            context.americasConifer(ink, 82, base: 128, height: 34)
            for (left, top, width) in [
                (96.0, 113.0, 28.0), (126.0, 109.0, 24.0), (152.0, 113.0, 28.0), (182.0, 107.0, 26.0),
            ] {
                house(&context, ink, left: left, top: top, width: width)
            }
            context.americasConifer(ink, 216, base: 129, height: 36)
            context.americasBush(ink, 206, base: 129.4, width: 14)
            context.ground(ink)
        }

        private static func house(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, left: Double, top: Double, width: Double
        ) {
            context.americasBox(ink.pale, left, top, width, 130 - top)
            context.americasBox(ink.stone, left + width - 7, top, 7, 130 - top)
            for offset in [0.0, width - 4] {
                context.americasBox(ink.americasSandShade, left + offset, top - 17, 4, 14)
                context.americasBox(ink.ridge, left + offset - 0.5, top - 17.6, 5, 1.4)
            }
            context.americasShape(
                ink.roof,
                [
                    (left - 1.6, top + 0.8), (left + 3, top - 12), (left + width - 3, top - 12),
                    (left + width + 1.6, top + 0.8),
                ])
            context.americasShape(
                ink.americasSandShade,
                [
                    (left + width - 7, top + 0.8), (left + width - 7.6, top - 12), (left + width - 3, top - 12),
                    (left + width + 1.6, top + 0.8),
                ])
            for offset in [5.0, width - 14] {
                context.americasBox(ink.pale, left + offset, top - 6.4, 5, 6)
                context.americasBox(ink.deep, left + offset + 1.3, top - 5.2, 2.4, 4)
                context.americasShape(
                    ink.ridge,
                    [(left + offset - 1, top - 6), (left + offset + 2.5, top - 10), (left + offset + 6, top - 6)])
            }
            for offset in stride(from: 2.6, to: width - 9, by: 5.4) {
                context.americasBox(ink.ridge, left + offset, top + 3.4, 3, 4.4)
                context.americasBox(ink.ridge, left + offset, top + 10.4, 3, 6)
            }
        }

        static let geese: NativeCountryTravel = { context, ink, travel in
            let seats = [(0.0, 0.0), (-20.0, -17.0), (-23.0, 23.0)]
            for (index, seat) in seats.enumerated() {
                let goose = context.americasPlaced(
                    CGPoint(x: 46 + 36 * travel + seat.0, y: 74 - 34 * travel + seat.1), scale: 0.98, turn: -12)
                fly(goose, ink, flap: sin(travel * 24 - Double(index) * 0.8))
            }
        }

        private static func fly(_ goose: GraphicsContext, _ ink: NativeCountryInk, flap: Double) {
            goose.americasShape(
                ink.mid, [(2, -1.4), (-4, -1.4), (-5, -4 - 5 * flap), (-1, -8 - 8 * flap), (2, -6 - 4 * flap)])
            goose.americasShape(ink.deep, [(-7, -0.8), (-12.6, -1.8), (-12, 1.2), (-7, 1.6)])
            goose.americasBlob(
                ink.americasWood, [(-8.4, 0), (-4, -2.8), (2, -2.8), (6, -0.8), (4, 2), (-2, 3), (-7, 2)])
            goose.americasBlob(ink.pale, [(-9, 1), (-5, 1.4), (1, 1.8), (4.6, 0.6), (3, 2.6), (-3, 3.4), (-8, 2.4)])
            goose.americasBend(ink.deep, 2, [(4.6, -0.6), (9, -0.6), (12.6, -1.6)])
            goose.americasOval(ink.deep, 11, -3.4, 4.4, 3.2)
            goose.americasShape(ink.deep, [(14.6, -2.6), (18, -1.2), (14.6, -0.8)])
            goose.americasOval(ink.pale, 11.6, -2.4, 1.8, 2.2)
            goose.americasShape(
                ink.americasWood,
                [
                    (4, -0.8), (-3.4, 0.4), (-7, -5 * flap), (-9.6, -15 * flap - 1), (-4, -12 * flap - 1),
                    (1, -7 * flap - 1),
                ])
            goose.americasShape(
                ink.ridge, [(-7, -5 * flap), (-9.6, -15 * flap - 1), (-4, -12 * flap - 1), (-4.6, -7 * flap)])
        }
    }
#endif
