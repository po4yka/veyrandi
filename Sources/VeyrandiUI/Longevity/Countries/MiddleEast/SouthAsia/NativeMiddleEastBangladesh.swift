#if os(iOS)
    import SwiftUI

    enum NativeBangladeshScene {
        static let garden: NativeCountryDrawing = { context, ink in
            context.middleEastClump([86, 112], width: 34, height: 26, ink.middleEastGreen)
            context.middleEastClump([212, 110], width: 40, height: 40, ink.middleEastGreen)
            context.middleEastCoconutPalm([82, 116], height: 46, lean: -4, ink)
            context.middleEastCoconutPalm([95, 116], height: 34, lean: 3, ink)
        }

        static let palace: NativeCountryDrawing = { context, ink in
            let pink = ink.middleEastClay
            wing(context, ink, [98, 62, 40, 50])
            wing(context, ink, [174, 62, 40, 50])
            context.middleEastBoxes(pink.base, [[136, 52, 40, 60]])
            context.middleEastBoxes(pink.shade, [[166, 52, 10, 60]])
            context.middleEastBoxes(ink.pale, [[134, 50.4, 44, 2.6], [134, 79, 44, 2.4]])
            context.middleEastPaint([
                (pink.light, [(138, 50.6), (156, 41.6), (174, 50.6)]),
                (pink.shade, [(144, 49.6), (156, 43.8), (168, 49.6)]),
            ])
            context.middleEastArches(ink.pale, [138, 56, 36, 23], count: 3, rise: 0.5)
            context.middleEastArches(ink.deep, [139.4, 58, 33.2, 21], count: 3, rise: 0.5)
            for left in [137.0, 149.0, 161.0, 173.0] {
                context.middleEastBoxes(ink.pale, [[left - 0.9, 54, 1.8, 25]])
            }
            dome(context, ink)
            stairs(context, ink)
        }

        static let ghat: NativeCountryDrawing = { context, ink in
            let green = ink.middleEastGreen
            context.middleEastMold([
                (green.base, [(48, 130), (66, 115), (96, 111.6), (130, 112.4), (180, 111.6), (226, 111), (232, 130)]),
                (green.shade, [(60, 130), (84, 117), (130, 116), (226, 115), (232, 130)]),
            ])
            for (center, size) in [(108.0, 7.0), (120.0, 6.0), (192.0, 6.0), (204.0, 7.0)] {
                context.middleEastClump([center, 115.4], width: size * 1.3, height: size, green)
            }
            context.middleEastPaint([
                (ink.stone, [(64, 122), (72, 117), (224, 117), (224, 122)]),
                (ink.pale, [(72, 117), (74, 115.4), (224, 115.4), (224, 117)]),
            ])
            for left in stride(from: 82.0, to: 220, by: 9) {
                context.middleEastBoxes(ink.slope, [[left, 118.6, 5.4, 1]])
            }
            context.middleEastSea(top: 121.6, from: 6, ink)
            context.middleEastSwell(ink.slope, [[56, 126, 15], [96, 127.4, 18], [146, 126, 18], [190, 127.6, 16]])
            context.middleEastSwell(ink.pale, [[78, 128.2, 9], [126, 128.6, 10], [172, 128.4, 9]], height: 1.1)
            context.ground(ink)
        }

        static func nouka(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 6 + 50 * travel, bob = sin(travel * 12) * 0.5, sweep = sin(travel * 22)
            context.middleEastWake([left + 6, 128.4], travel: travel, ink)
            var place = context.middleEastPlaced(left, 128 + bob)
            place.rotate(by: .degrees(sin(travel * 12 + 1) * 1))
            place.middleEastLine(ink.middleEastSand.shade, 1.1, [(8, -14), (-1 + sweep * 2, -2)])
            place.middleEastMold([
                (
                    ink.deep,
                    [
                        (0 + sweep * 2, -3.6), (-3.4 + sweep * 2.4, 2.4), (-1.4 + sweep * 2.4, 2.8),
                        (1.6 + sweep * 2, -2.6),
                    ]
                )
            ])
            cover(place, ink)
            let hull = Path.middleEastSmooth([
                (-1, -15), (5, -8.6), (14, -5.4), (25, -5), (36, -7.4), (45, -14.6), (43, -8), (36, -1.6), (24, 0.8),
                (12, 0), (4, -5),
            ])
            place.middleEastInside(hull, ink.deep) { inner in
                inner.middleEastLine(
                    ink.middleEastSand.base, 1.6,
                    [(-1.4, -14.6), (5, -8.2), (14, -5), (25, -4.6), (36, -7), (45.4, -14.2)])
                inner.middleEastLine(ink.roof, 0.9, [(2, -8), (12, -2.4), (25, -1.6), (37, -4.4), (44, -10)])
            }
            place.middleEastSwell(ink.pale, [[30, 1, 12]], height: 2)
        }

        private static func cover(_ place: GraphicsContext, _ ink: NativeCountryInk) {
            let mat = ink.middleEastSand
            let roof = Path.middleEastSmooth([
                (12, -4), (12.4, -12), (15, -16.6), (22, -18), (30, -16.4), (32.6, -11.6), (33, -4),
            ])
            place.middleEastInside(roof, mat.base) { inner in
                for rib in stride(from: 14.0, to: 34, by: 4) {
                    inner.middleEastLine(mat.shade, 1, [(rib - 0.6, -3), (rib + 0.4, -20)])
                }
                inner.middleEastLine(mat.dark, 0.9, [(11, -9.4), (22, -11.4), (34, -9.4)])
            }
            place.middleEastMold([(ink.deep, [(28.6, -4), (28.8, -10), (31, -13.4), (33, -10), (33.2, -4)])])
        }

        private static func wing(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: SIMD4<Double>) {
            let pink = ink.middleEastClay, left = frame.x, top = frame.y, width = frame.z, middle = top + frame.w / 2
            context.middleEastBoxes(pink.light, [[left, top, width, frame.w]])
            context.middleEastBoxes(
                ink.pale, [[left - 1, top - 1.6, width + 2, 2.6], [left - 1, middle - 1, width + 2, 2.4]])
            for level in [top + 4.6, middle + 4.8] {
                context.middleEastArches(ink.pale, [left + 1, level, width - 2, 19], count: 5, rise: 0.52)
                context.middleEastArches(ink.ridge, [left + 1.8, level + 1.2, width - 3.6, 17.8], count: 5, rise: 0.52)
                context.middleEastBoxes(pink.base, [[left, level + 14, width, 1], [left, level + 17.4, width, 1.6]])
                for post in stride(from: left + 1, to: left + width, by: 2.6) {
                    context.middleEastBoxes(pink.light, [[post, level + 14, 1, 4]])
                }
            }
            for side in [left, left + width - 7] {
                context.middleEastBoxes(pink.base, [[side, top - 6, 7, frame.w + 6]])
                context.middleEastBoxes(ink.pale, [[side - 0.8, top - 7, 8.6, 1.8]])
                context.middleEastBoxes(ink.ridge, [[side + 2, top + 6, 3, 9], [side + 2, middle + 6, 3, 9]])
                context.middleEastDome(CGPoint(x: side + 3.5, y: top - 7), width: 6, height: 4.6, ink.pale, ink.stone)
                context.middleEastBoxes(ink.pale, [[side + 3, top - 14, 1, 4]])
            }
        }

        private static func dome(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let pink = ink.middleEastClay
            context.middleEastBoxes(pink.light, [[143, 33, 18, 10]])
            context.middleEastBoxes(pink.shade, [[161, 33, 8, 10]])
            context.middleEastArches(ink.ridge, [143, 34.6, 26, 7.4], count: 5, rise: 0.7)
            context.middleEastBoxes(ink.pale, [[141, 31.6, 30, 2]])
            context.middleEastDome(CGPoint(x: 156, y: 31.8), width: 27, height: 17, pink.base, pink.shade)
            for (start, bend) in [(146.6, 150.0), (152.6, 154.4), (159.8, 157.6), (165.6, 161.6)] {
                context.middleEastLine(
                    pink.light, 0.9, [(start, 31), (start + (bend - start) * 0.2, 24), (bend, 16.6)])
            }
            context.middleEastBoxes(ink.pale, [[154.4, 13.4, 3.2, 2.6], [155.5, 7, 1, 7]])
            context.disc(CGPoint(x: 156, y: 11), 1.3, ink.accent)
        }

        private static func stairs(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let steps = ink.middleEastChalk
            for row in 0..<9 {
                let level = 81 + Double(row) * 4, half = 15 + Double(row) * 2.4
                context.middleEastBoxes(
                    row.isMultiple(of: 2) ? steps.light : steps.shade, [[156 - half, level, half * 2, 4]])
                context.middleEastBoxes(steps.dark, [[156 - half, level + 3.2, half * 2, 0.8]])
            }
            for side in [-1.0, 1.0] {
                context.middleEastPaint([
                    (
                        ink.middleEastClay.base,
                        [
                            (156 + side * 15, 78), (156 + side * 18, 78), (156 + side * 39, 113),
                            (156 + side * 39, 117), (156 + side * 35, 117),
                        ]
                    ),
                    (
                        ink.pale,
                        [
                            (156 + side * 14.4, 76.4), (156 + side * 18.4, 76.4), (156 + side * 40, 111.6),
                            (156 + side * 40, 114), (156 + side * 37, 113.4),
                        ]
                    ),
                ])
            }
        }
    }
#endif
