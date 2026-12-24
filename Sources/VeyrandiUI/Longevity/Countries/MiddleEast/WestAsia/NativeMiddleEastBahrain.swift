#if os(iOS)
    import SwiftUI

    enum NativeBahrainScene {
        static let desert: NativeCountryDrawing = { context, ink in
            context.middleEastMold([
                (ink.haze, [(38, 138), (66, 112), (96, 102), (130, 99), (176, 101), (234, 95), (244, 138)]),
                (ink.stone, [(54, 138), (90, 114), (134, 110), (190, 111), (234, 106), (244, 138)]),
            ])
        }

        static let tree: NativeCountryDrawing = { context, ink in
            let green = ink.middleEastGreen
            for (spot, width, height) in [
                (SIMD2(112.0, 88.0), 34.0, 22.0), (SIMD2(142.0, 64.0), 36.0, 24.0), (SIMD2(184.0, 62.0), 40.0, 26.0),
                (SIMD2(206.0, 84.0), 34.0, 24.0),
            ] {
                context.middleEastClump(
                    spot, width: width, height: height,
                    NativeMiddleEastTone(light: green.shade, base: green.shade, shade: green.dark, dark: green.dark))
            }
            branches(context, ink)
            for (spot, width, height) in [
                (SIMD2(98.0, 94.0), 26.0, 17.0), (SIMD2(118.0, 80.0), 30.0, 20.0), (SIMD2(132.0, 56.0), 28.0, 20.0),
                (SIMD2(154.0, 46.0), 36.0, 25.0), (SIMD2(178.0, 50.0), 32.0, 23.0), (SIMD2(198.0, 66.0), 30.0, 21.0),
                (SIMD2(212.0, 86.0), 26.0, 18.0), (SIMD2(140.0, 73.0), 22.0, 13.0), (SIMD2(178.0, 74.0), 24.0, 14.0),
                (SIMD2(136.0, 69.0), 15.0, 10.0), (SIMD2(152.0, 60.0), 18.0, 11.0), (SIMD2(177.0, 63.0), 18.0, 11.0),
                (SIMD2(125.0, 91.0), 16.0, 10.0),
                (SIMD2(197.0, 78.0), 16.0, 10.0),
            ] {
                context.middleEastClump(spot, width: width, height: height, green)
                fringe(context, spot, width: width, green)
            }
        }

        static let mound: NativeCountryDrawing = { context, ink in
            let sand = ink.middleEastSand
            context.middleEastMold([
                (
                    sand.shade,
                    [(76, 138), (104, 118), (134, 111), (156, 108.6), (180, 111), (206, 116), (236, 115), (244, 138)]
                ),
                (
                    sand.base,
                    [(8, 138), (40, 126), (84, 121), (128, 118), (158, 113), (190, 120), (234, 122), (244, 138)]
                ),
                (
                    sand.light,
                    [(28, 134), (56, 125.4), (92, 122), (126, 120), (150, 116.6), (134, 124), (96, 127), (60, 130)]
                ),
            ])
            for (left, top, width) in [
                (118.0, 116.0, 9.0), (128.6, 113.6, 8.0), (171.0, 113.0, 9.0), (181.6, 116.0, 10.0),
                (193.4, 118.6, 8.0),
            ] {
                context.middleEastPaint([
                    (
                        sand.light,
                        [(left, top), (left + 2, top - 1.8), (left + width + 1.6, top - 1.8), (left + width, top)]
                    ),
                    (sand.shade, [(left, top), (left + width, top), (left + width, top + 4.6), (left, top + 4.6)]),
                    (
                        sand.dark,
                        [
                            (left + width, top), (left + width + 1.6, top - 1.8), (left + width + 1.6, top + 2.8),
                            (left + width, top + 4.6),
                        ]
                    ),
                ])
            }
            context.middleEastSwell(sand.shade, [[104, 126, 24], [140, 124.6, 26], [180, 127, 28]], height: 1.2)
            for (center, size) in [(206.0, 13.0), (216.0, 10.0), (112.0, 9.0)] {
                context.middleEastClump([center, 130], width: size, height: size * 0.5, ink.middleEastGreen)
            }
            context.ground(ink)
        }

        static func gazelle(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeMiddleEastAntelopes.gazelle(
                context.middleEastPlaced(12 + 34 * travel, 129, scale: 0.96), ink,
                NativeMiddleEastGait(reach: 6, lift: 5, stance: 0.44, distance: 46, scale: 0.96, travel: travel))
        }

        private static func branches(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let bark = ink.middleEastClay.dark, lit = ink.middleEastClay.shade
            for (first, last, points) in [
                (7.0, 2.0, [(152.0, 117.0), (147, 104), (138, 95), (122, 90), (104, 91)]),
                (7.0, 2.0, [(158.0, 117.0), (164, 103), (176, 93), (194, 86), (210, 84)]),
                (8.0, 2.4, [(155.0, 118.0), (153, 102), (155, 86), (150, 66), (152, 46)]),
                (5.0, 1.6, [(155.0, 92.0), (164, 78), (174, 62), (178, 48)]),
                (4.0, 1.4, [(153.0, 82.0), (144, 70), (134, 58)]),
                (4.0, 1.4, [(140.0, 97.0), (130, 86), (120, 76)]), (4.0, 1.4, [(174.0, 95.0), (186, 78), (198, 66)]),
            ] {
                for (index, spot) in points.dropLast().enumerated() {
                    let next = points[index + 1], step = (last - first) / Double(points.count - 1)
                    context.fill(
                        .middleEastTaper(
                            [spot.0, spot.1], [next.0, next.1], (first + step * Double(index)) / 2,
                            (first + step * Double(index + 1)) / 2),
                        with: .color(bark))
                }
            }
            context.middleEastLine(lit, 1.6, [(152.4, 116), (150.4, 102), (152.6, 88), (148.4, 68)])
            context.middleEastLine(lit, 1.2, [(149, 110), (143, 98), (128, 91)])
        }

        private static func fringe(
            _ context: GraphicsContext, _ spot: SIMD2<Double>, width: Double, _ tone: NativeMiddleEastTone
        ) {
            for index in 0..<Int(width / 3.4) {
                let left = spot.x - width * 0.46 + Double(index) * 3.4, drop = [3.4, 5.6, 2.6, 4.6][index % 4]
                context.middleEastPaint([
                    (
                        tone.shade,
                        [(left - 2.2, spot.y - 1), (left + 2.2, spot.y - 1), (left - 0.4, spot.y + drop * 0.6)]
                    )
                ])
            }
        }
    }
#endif
