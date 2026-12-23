#if os(iOS)
    import SwiftUI

    enum NativeAlgeriaScene {
        private static let center = 164.0

        static let plateau: NativeCountryDrawing = { context, ink in
            let sand = ink.middleEastSand
            let ridge = Path.polygon([
                (60, 134), (78, 112), (90, 104), (112, 102), (120, 94), (200, 90), (224, 86), (224, 134),
            ])
            context.middleEastInside(ridge, sand.light) { inner in
                inner.middleEastPaint([
                    (sand.base, [(78, 112), (90, 104), (112, 102), (106, 116), (112, 134), (84, 134)]),
                    (sand.shade, [(90, 104), (112, 102), (120, 94), (124, 134), (100, 134), (104, 114)]),
                ])
                for level in [108.0, 115.0] { inner.middleEastBoxes(sand.shade, [[60, level, 70, 0.9]]) }
            }
        }

        static let town: NativeCountryDrawing = { context, ink in
            let clay = ink.middleEastClay
            context.middleEastMold([
                (
                    clay.shade,
                    [
                        (98, 128), (112, 106), (128, 86), (146, 64), (164, 52), (182, 64), (202, 84), (226, 104),
                        (236, 128),
                    ]
                )
            ])
            minaret(context, ink)
            for row in 0..<7 {
                let level = 58 + Double(row) * 9.6, spread = 14 + Double(row) * 9.6, count = 3 + row
                for index in 0..<count {
                    let step = spread * 2 / Double(count), jog = [0.0, 1.6, -1.4, 0.8][(index + row) % 4],
                        width = step + [1.4, 0.4, 2.4][(index * 2 + row) % 3]
                    house(
                        context, ink, [center - spread + step * Double(index), level + jog, width, 14],
                        style: (index * 3 + row * 2) % 5)
                }
            }
        }

        static let oasis: NativeCountryDrawing = { context, ink in
            let sand = ink.middleEastSand, green = ink.middleEastGreen
            for (spot, width, height) in [
                (SIMD2(104.0, 123.0), 20.0, 10.0), (SIMD2(126.0, 124.0), 22.0, 8.0), (SIMD2(152.0, 124.0), 22.0, 8.0),
                (SIMD2(184.0, 124.0), 26.0, 9.0), (SIMD2(212.0, 123.0), 26.0, 13.0),
            ] { context.middleEastClump(spot, width: width, height: height, green) }
            for (place, height, lean) in [
                (104.0, 32.0, -3.0), (118.0, 23.0, 2.0), (192.0, 25.0, -2.0), (206.0, 37.0, 3.0), (217.0, 28.0, 2.0),
            ] { context.middleEastDatePalm([place, 123], height: height, lean: lean, ink) }
            context.middleEastMold([
                (sand.shade, [(28, 138), (62, 123), (98, 119.6), (132, 123), (172, 121.6), (234, 119), (244, 138)]),
                (sand.base, [(4, 138), (36, 127), (78, 122.4), (116, 125), (160, 124.6), (244, 122.6), (244, 138)]),
                (sand.light, [(20, 134), (46, 126.8), (76, 123.4), (106, 125.4), (84, 127.8), (50, 130.4)]),
            ])
            context.middleEastSwell(sand.shade, [[88, 128.4, 24], [132, 127.8, 26], [178, 128, 26]], height: 1.2)
            for (place, size) in [(98.0, 9.0), (146.0, 8.0)] {
                context.middleEastClump([place, 130], width: size, height: size * 0.5, green)
            }
            context.ground(ink)
        }

        static func fennec(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeMiddleEastFennec.walk(
                context.middleEastPlaced(20 + 29 * travel, 129, scale: 1.16), ink,
                NativeMiddleEastGait(reach: 3.4, lift: 2.4, distance: 29, scale: 1.16, travel: travel))
        }

        private static func minaret(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let sand = ink.middleEastSand
            context.middleEastPaint([
                (sand.light, [(center - 4, 16), (center + 0.6, 16), (center + 1.6, 62), (center - 8, 62)]),
                (sand.shade, [(center + 0.6, 16), (center + 4, 16), (center + 8, 62), (center + 1.6, 62)]),
                (
                    sand.light,
                    [(center - 4.4, 17), (center - 4, 11), (center - 3, 8), (center - 2, 11), (center - 1.8, 17)]
                ),
                (
                    sand.shade,
                    [(center + 1.8, 17), (center + 2, 11), (center + 3, 8), (center + 4, 11), (center + 4.4, 17)]
                ),
                (
                    sand.base,
                    [(center - 1.4, 17), (center - 1, 11.4), (center, 9), (center + 1, 11.4), (center + 1.4, 17)]
                ),
            ])
            context.middleEastBoxes(sand.dark, [[center - 4.4, 17, 8.8, 0.9]])
            for (level, half) in [(21.0, 0.9), (29.0, 1), (38.0, 1.1), (48.0, 1.2)] {
                context.middleEastBoxes(
                    ink.ridge,
                    [[center - 2.6 - half * 0.4, level, half * 1.4, 3.4], [center + 2.6, level, half * 1.1, 3.4]])
            }
        }

        private static func house(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: SIMD4<Double>, style: Int
        ) {
            let sand = ink.middleEastSand, clay = ink.middleEastClay
            let front = [sand.light, clay.light, sand.base, ink.haze, sand.light][style],
                side = [sand.shade, clay.shade, sand.dark, ink.slope, sand.shade][style], split = frame.z * 0.68
            context.middleEastBoxes(front, [[frame.x, frame.y, split + 0.3, frame.w]])
            context.middleEastBoxes(side, [[frame.x + split, frame.y, frame.z - split, frame.w]])
            context.middleEastBoxes(ink.pale, [[frame.x - 0.3, frame.y - 0.7, frame.z + 0.6, 1.4]])
            switch style {
            case 0:
                context.middleEastArches(
                    clay.dark, [frame.x + 1.2, frame.y + 3.4, split - 2, 4.8], count: 2, rise: 1.4)
            case 1:
                context.middleEastBoxes(
                    ink.ridge,
                    [[frame.x + 1.6, frame.y + 3.4, 1.4, 2], [frame.x + split * 0.62, frame.y + 3.4, 1.4, 2]])
            case 2: context.middleEastBoxes(clay.dark, [[frame.x + split * 0.36, frame.y + 3.6, 2.4, 5.4]])
            case 3:
                context.middleEastArches(
                    ink.ridge, [frame.x + 1.4, frame.y + 3.4, split - 2.4, 4.4], count: 3, rise: 1)
            default:
                context.middleEastBoxes(
                    ink.ridge,
                    [[frame.x + split * 0.4, frame.y + 3.2, 1.5, 2.2], [frame.x + split + 1, frame.y + 3.4, 1.1, 2]])
            }
        }
    }

    enum NativeMiddleEastFennec {
        static func walk(_ context: GraphicsContext, _ ink: NativeCountryInk, _ gait: NativeMiddleEastGait) {
            let coat = ink.accent.mix(with: ink.pale, by: 0.52), shade = ink.accent.mix(with: ink.ridge, by: 0.34),
                sway = sin(gait.phase * 2 * .pi)
            context.middleEastMold([
                (
                    shade,
                    [
                        (4, -11), (-1, -12.6), (-7, -11 + sway), (-13, -6.4 + sway * 1.6), (-16, -2 + sway * 1.8),
                        (-10, -2.6 + sway * 1.4), (-3, -5.4), (3, -7.6),
                    ]
                ),
                (
                    ink.deep,
                    [
                        (-11, -7.6 + sway * 1.4), (-13.4, -6.2 + sway * 1.6), (-16.4, -1.8 + sway * 1.8),
                        (-11.4, -3 + sway * 1.5),
                    ]
                ),
                (
                    coat,
                    [
                        (3, -10.6), (-1, -11.8), (-6.6, -10 + sway), (-9.6, -7.4 + sway * 1.2), (-4, -7.4 + sway * 0.6),
                        (2, -8.4),
                    ]
                ),
            ])
            for (hip, offset, hind) in [(5.6, 0.5, true), (15.8, 0.75, false)] {
                limb(context, ink, (hip, hind), gait.foot(offset), shade)
            }
            context.middleEastMold([
                (
                    coat,
                    [
                        (1.8, -9.6), (4.6, -13), (10, -13.6), (15, -13.4), (19, -15.4), (20.6, -11), (17.6, -7),
                        (11, -6.2), (4.6, -6.4),
                    ]
                ), (ink.pale, [(8, -7.4), (13, -8), (18, -10), (20.4, -10.4), (17.4, -6.8), (11, -6.2)]),
                (shade, [(5, -12.8), (10, -13.4), (15, -13.2), (12, -12), (7, -11.8)]),
            ])
            for (hip, offset, hind) in [(4.6, 0.0, true), (15, 0.25, false)] {
                limb(context, ink, (hip, hind), gait.foot(offset), coat)
            }
            head(context.middleEastPlaced(19.6, -15.6 + sin(gait.phase * 4 * .pi) * 0.4), ink, coat, shade)
        }

        private static func limb(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ joint: (Double, Bool), _ step: SIMD2<Double>,
            _ color: Color
        ) {
            let (hip, hind) = joint
            context.middleEastLimb(
                NativeMiddleEastLimb(
                    hip: [hip, -8.6], upper: 4.4, lower: 5.2, width: [hind ? 4.2 : 3, 1.8, 1.5], hind: hind),
                step, color, hoof: ink.pale)
        }

        private static func head(_ place: GraphicsContext, _ ink: NativeCountryInk, _ coat: Color, _ shade: Color) {
            let blush = ink.middleEastClay.light
            place.middleEastPaint([
                (shade, [(2.6, -4), (4.6, -14.4), (8, -11), (7, -3)]),
                (blush, [(4, -4), (5.2, -12), (7, -10), (6, -3.4)]),
            ])
            place.middleEastPaint([
                (coat, [(-3.4, -2), (-6.4, -9.4), (-4.6, -14), (0.4, -10), (2.6, -3)]),
                (blush, [(-2.4, -3), (-4.8, -9), (-3.8, -12), (-0.4, -9), (1.2, -3.4)]),
            ])
            place.middleEastMold([
                (
                    coat,
                    [
                        (-3.8, -1), (-1.6, -4.4), (3, -5), (7, -2.8), (11.4, 0.8), (10.4, 2.4), (6, 2.8), (1.4, 3.6),
                        (-2.6, 2.6),
                    ]
                ), (ink.pale, [(5.4, -0.4), (9, 0), (11.2, 1), (10.2, 2.4), (6, 2.8), (2, 3.4), (1.6, 1.6)]),
            ])
            place.disc(CGPoint(x: 4.8, y: -1.4), 1, ink.deep)
            place.disc(CGPoint(x: 11, y: 0.9), 0.9, ink.deep)
            place.disc(CGPoint(x: 5.1, y: -1.8), 0.35, ink.pale)
        }
    }
#endif
