#if os(iOS)
    import SwiftUI

    enum NativeTunisiaScene {
        static let headland: NativeCountryDrawing = { context, ink in
            let green = ink.middleEastGreen, clay = ink.middleEastClay
            context.middleEastMold([(ink.haze, [(64, 120), (92, 104), (118, 96), (150, 96), (150, 124), (64, 124)])])
            let cliff = Path.middleEastSmooth([
                (86, 138), (94, 118), (102, 104), (106, 92), (116, 80), (130, 70), (150, 60), (180, 48), (208, 40),
                (236, 38), (244, 138),
            ])
            context.middleEastInside(cliff, clay.light) { inner in
                inner.middleEastMold([
                    (clay.shade, [(96, 138), (108, 112), (112, 96), (122, 100), (118, 120), (122, 138)]),
                    (clay.base, [(126, 138), (128, 108), (140, 100), (148, 138)]),
                ])
                for (spot, width, height) in [
                    (SIMD2(118.0, 92.0), 26.0, 14.0), (SIMD2(136.0, 78.0), 28.0, 14.0),
                    (SIMD2(108.0, 108.0), 18.0, 10.0), (SIMD2(130.0, 112.0), 28.0, 14.0),
                ] { inner.middleEastClump(spot, width: width, height: height, green) }
            }
            context.middleEastDatePalm([200, 60], height: 44, lean: 4, ink)
            context.middleEastFlame([150, 72], width: 7, height: 34, green)
            context.middleEastFlame([158, 72], width: 6, height: 25, green)
        }

        static let houses: NativeCountryDrawing = { context, ink in
            for frame in [
                SIMD4(166.0, 42.0, 24.0, 30.0), SIMD4(192.0, 50.0, 32.0, 30.0), SIMD4(136.0, 62.0, 28.0, 30.0),
                SIMD4(122.0, 80.0, 20.0, 34.0),
            ] { block(context, ink, frame) }
            for (center, base, width) in [(178.0, 42.0, 17.0), (149.0, 62.0, 15.0)] {
                context.middleEastDome(
                    CGPoint(x: center, y: base), width: width, height: width * 0.5, ink.pale, ink.stone)
                context.middleEastBoxes(ink.slope, [[center - 0.5, base - width * 0.5 - 3, 1, 3.6]])
            }
            for (left, top) in [
                (171.0, 50.0), (181.0, 50.0), (197.0, 57.0), (141.0, 69.0), (152.0, 69.0), (126.0, 86.0),
            ] { grille(context, ink, [left, top]) }
            block(context, ink, [140, 78, 50, 42])
            block(context, ink, [188, 70, 36, 50])
            balcony(context, ink, [148, 84], bays: 3)
            balcony(context, ink, [198, 77], bays: 3)
            door(context, ink, [171, 121], size: 1.1)
            door(context, ink, [206, 121], size: 0.96)
            grille(context, ink, [145, 105])
            grille(context, ink, [186, 80])
            door(context, ink, [131, 114], size: 0.62)
        }

        static let bay: NativeCountryDrawing = { context, ink in
            let sand = ink.middleEastSand, green = ink.middleEastGreen
            context.middleEastPaint([
                (sand.shade, [(112, 126), (118, 119), (224, 119), (224, 126)]),
                (sand.light, [(117, 118.4), (224, 118.4), (224, 120.2), (116, 120.2)]),
            ])
            for left in stride(from: 122.0, to: 220, by: 7) {
                context.middleEastBoxes(sand.dark, [[left, 121.6, 4, 0.9]])
            }
            let blooms: [(SIMD2<Double>, Double)] = [([144, 101], 13), ([193, 100], 13), ([219, 82], 16)]
            for (spot, width) in blooms { flowers(context, ink, spot, width) }
            context.middleEastLine(ink.middleEastClay.dark, 1.4, [(141, 120), (141.6, 108), (144, 99)])
            context.middleEastLine(ink.middleEastClay.dark, 1.4, [(190.6, 120), (190, 108), (192, 98)])
            context.middleEastSea(top: 121.4, from: 8, ink)
            for (left, width) in [(106.0, 12.0), (117.0, 9.0), (97.0, 8.0)] {
                context.middleEastMold([
                    (
                        ink.ridge,
                        [
                            (left, 126), (left + 1, 121), (left + width * 0.5, 118.6), (left + width, 121.4),
                            (left + width, 126),
                        ]
                    ),
                    (
                        ink.stone,
                        [
                            (left + 1.6, 121.4), (left + width * 0.46, 119.2), (left + width * 0.7, 120.6),
                            (left + 3, 122.4),
                        ]
                    ),
                ])
            }
            context.middleEastSwell(ink.slope, [[44, 125, 18], [84, 128, 20], [134, 126.4, 20], [180, 128, 20]])
            context.middleEastSwell(
                ink.pale, [[66, 128, 10], [110, 127.6, 11], [158, 128.8, 11], [196, 126, 10]], height: 1.1)
            for (spot, width) in [(SIMD2(124.0, 120.0), 13.0), (SIMD2(217.0, 121.0), 15.0)] {
                context.middleEastClump(spot, width: width, height: width * 0.6, green)
            }
            context.ground(ink)
        }

        static func boat(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 10 + 32 * travel
            context.middleEastWake([left + 3, 128], travel: travel, ink)
            var place = context.middleEastPlaced(left, 128 + sin(travel * 12) * 0.5)
            place.rotate(by: .degrees(sin(travel * 12 + 0.8) * 1.6))
            place.middleEastLine(ink.middleEastClay.dark, 1.5, [(28, -6), (28.6, -35)])
            place.middleEastLine(ink.middleEastClay.dark, 1.1, [(28.4, -14), (12, -28)])
            for end in [(48.6, -15.0), (4.0, -9.0)] { place.middleEastLine(ink.ridge, 0.7, [(28.6, -34), end]) }

            place.middleEastMold([
                (
                    ink.accent,
                    [
                        (28.4, -15.4), (23, -21), (16, -26.4), (11, -29.6), (10.4, -27.6), (15, -23), (20, -17.6),
                        (26.6, -12.6),
                    ]
                )
            ])
            place.middleEastPaint([
                (ink.roof, [(22, -21.6), (23.6, -20.4), (21.4, -17.2), (20, -18.4)]),
                (ink.roof, [(16.6, -26.4), (18.2, -25), (16, -21.8), (14.6, -23.2)]),
            ])
            place.middleEastPaint([
                (ink.pale, [(9, -19), (21, -19), (22, -6), (8, -6)]),
                (ink.mid, [(7.4, -21), (22.6, -21), (22.6, -18.4), (7.4, -18.4)]),
                (ink.deep, [(11, -16.6), (14.6, -16.6), (14.6, -12), (11, -12)]),
                (ink.deep, [(16.4, -16.6), (20.4, -16.6), (20.8, -12), (16.4, -12)]),
            ])
            let hull = Path.middleEastSmooth([
                (0, -10), (10, -7.4), (24, -7), (38, -9.4), (51, -16), (47, -6), (40, 0.6), (22, 1.6), (5, 0.6),
                (1, -4),
            ])
            place.middleEastInside(hull, ink.mid) { inner in
                inner.middleEastLine(ink.pale, 2.2, [(-2, -8.6), (10, -6), (24, -5.6), (38, -8), (52, -15)])
                inner.middleEastLine(ink.accent, 1, [(-2, -5.4), (10, -3), (24, -2.6), (38, -4.6), (50, -10)])
                inner.middleEastMold([(ink.roof, [(-2, -1), (22, 0), (46, -2.4), (46, 5), (-2, 5)])])
            }
            for spot in [(33.0, -10.4), (36.4, -11.4), (39.6, -12.6)] {
                place.disc(CGPoint(x: spot.0, y: spot.1), 1.7, ink.accent)
            }
            place.middleEastSwell(ink.pale, [[36, 1, 14]], height: 2.2)
        }
    }

    extension NativeTunisiaScene {
        private static func block(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: SIMD4<Double>) {
            context.middleEastBoxes(ink.pale, [frame])
            context.middleEastBoxes(ink.stone, [[frame.x + frame.z * 0.8, frame.y, frame.z * 0.2, frame.w]])
            context.middleEastBoxes(
                ink.haze,
                [[frame.x - 0.8, frame.y - 1.4, frame.z + 1.6, 2.6], [frame.x, frame.y + 3.4, frame.z * 0.8, 0.9]])
        }

        private static func grille(_ context: GraphicsContext, _ ink: NativeCountryInk, _ spot: SIMD2<Double>) {
            context.middleEastBoxes(ink.middleEastSand.base, [[spot.x - 0.9, spot.y - 0.9, 6.8, 8.8]])
            context.middleEastBoxes(ink.mid, [[spot.x, spot.y, 5, 7]])
            context.middleEastBoxes(
                ink.haze,
                [
                    [spot.x + 1.2, spot.y + 0.8, 0.8, 5.4], [spot.x + 3, spot.y + 0.8, 0.8, 5.4],
                    [spot.x + 0.6, spot.y + 3, 3.8, 0.8],
                ])
        }

        private static func balcony(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ spot: SIMD2<Double>, bays: Int
        ) {
            let width = Double(bays) * 5.4 + 1.4
            context.middleEastPaint([
                (
                    ink.ridge,
                    [(spot.x - 1.6, spot.y), (spot.x + width / 2, spot.y - 3.4), (spot.x + width + 1.6, spot.y)]
                ),
                (
                    ink.mid,
                    [(spot.x, spot.y), (spot.x + width, spot.y), (spot.x + width, spot.y + 14), (spot.x, spot.y + 14)]
                ),
                (
                    ink.ridge,
                    [
                        (spot.x - 1, spot.y + 13.4), (spot.x + width + 1, spot.y + 13.4),
                        (spot.x + width - 2, spot.y + 17), (spot.x + 2, spot.y + 17),
                    ]
                ),
            ])
            for bay in 0..<bays {
                let left = spot.x + 1.4 + Double(bay) * 5.4
                context.fill(.middleEastArch([left, spot.y + 1.6, 4, 6.4], rise: 2), with: .color(ink.haze))
                context.middleEastBoxes(
                    ink.mid, [[left + 1.6, spot.y + 1.6, 0.8, 6.4], [left, spot.y + 4.6, 4, 0.8]])
                context.middleEastBoxes(ink.ridge, [[left, spot.y + 9.4, 4, 3]])
            }
        }

        private static func door(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ spot: SIMD2<Double>, size: Double
        ) {
            let place = context.middleEastPlaced(spot.x, spot.y, scale: size), sand = ink.middleEastSand
            place.middleEastBoxes(sand.base, [[-8.6, -25, 17.2, 25]])
            place.middleEastBoxes(sand.shade, [[-9.4, -26, 18.8, 1.8], [-8.6, -13, 2.2, 1.2], [6.4, -13, 2.2, 1.2]])
            place.fill(.middleEastArch([-6.4, -22.6, 12.8, 22.6], rise: 6.4), with: .color(ink.mid))
            place.middleEastBoxes(ink.ridge, [[-0.4, -22, 0.8, 22]])
            var studs = Path()
            for (left, top) in [
                (-4.4, -15.0), (-2.4, -15.0), (2.4, -15.0), (4.4, -15.0), (-3.4, -12.0), (3.4, -12.0), (-4.4, -6.0),
                (-2.4, -6.0), (2.4, -6.0), (4.4, -6.0), (-3.4, -3.0), (3.4, -3.0), (-2.6, -18.6), (2.6, -18.6),
            ] {
                studs.addEllipse(in: CGRect(x: left - 0.6, y: top - 0.6, width: 1.2, height: 1.2))
            }
            place.fill(studs, with: .color(ink.deep))
            for left in [-1.8, 1.8] { place.disc(CGPoint(x: left, y: -9), 0.9, ink.accent) }
        }

        private static func flowers(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ spot: SIMD2<Double>, _ width: Double
        ) {
            let bloom = NativeMiddleEastTone(
                light: ink.middleEastClay.light, base: ink.roof, shade: ink.middleEastClay.shade,
                dark: ink.middleEastClay.dark)
            context.middleEastClump(
                [spot.x + 1.4, spot.y + 1.6], width: width * 1.3, height: width * 0.86, ink.middleEastGreen)
            context.middleEastClump([spot.x - 1.6, spot.y - 0.6], width: width, height: width * 0.62, bloom)
            context.middleEastClump(
                [spot.x + width * 0.4, spot.y + 3], width: width * 0.62, height: width * 0.42, bloom)
            context.middleEastClump(
                [spot.x - width * 0.42, spot.y + 4], width: width * 0.5, height: width * 0.38, bloom)
        }
    }
#endif
