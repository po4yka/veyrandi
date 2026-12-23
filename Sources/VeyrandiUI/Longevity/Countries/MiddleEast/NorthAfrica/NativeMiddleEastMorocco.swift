#if os(iOS)
    import SwiftUI

    enum NativeMoroccoScene {
        static let atlas: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([
                (
                    ink.stone,
                    [
                        (58, 134), (76, 104), (90, 90), (100, 74), (110, 66), (120, 52), (128, 58), (138, 44),
                        (150, 56), (160, 48), (176, 62), (190, 50), (204, 60), (224, 54), (224, 134),
                    ]
                ),
                (
                    ink.pale,
                    [
                        (100, 74), (110, 66), (120, 52), (128, 58), (138, 44), (150, 56), (160, 48), (176, 62),
                        (190, 50), (204, 60), (224, 54), (224, 62), (206, 70), (190, 60), (178, 72), (162, 60),
                        (150, 68), (140, 58), (128, 72), (120, 64), (108, 78),
                    ]
                ),
                (ink.slope, [(138, 58), (150, 68), (156, 90), (150, 134), (134, 134), (140, 96)]),
                (ink.slope, [(120, 64), (128, 72), (126, 100), (112, 134), (104, 134), (116, 96)]),
            ])
        }

        static let ksar: NativeCountryDrawing = { context, ink in
            let clay = ink.middleEastClay, sand = ink.middleEastSand
            let hill = Path.middleEastSmooth([
                (72, 140), (92, 116), (110, 96), (128, 76), (146, 54), (160, 38), (174, 34), (190, 44), (206, 60),
                (234, 76), (240, 140),
            ])
            context.middleEastInside(hill, sand.light) { inner in
                inner.middleEastPaint([
                    (sand.shade, [(168, 30), (176, 50), (170, 74), (190, 140), (240, 140), (240, 60), (196, 40)])
                ])
                for (left, top) in [(140.0, 66.0), (152.0, 52.0), (196.0, 60.0), (126.0, 84.0)] {
                    inner.middleEastMold([
                        (sand.base, [(left, top), (left + 7, top - 4), (left + 12, top), (left + 6, top + 3)])
                    ])
                }
            }
            granary(context, ink)
            for frame in [
                SIMD4(147.0, 57.0, 13.0, 30.0), SIMD4(186.0, 58.0, 13.0, 34.0), SIMD4(130.0, 74.0, 13.0, 30.0),
                SIMD4(202.0, 68.0, 14.0, 36.0),
            ] { tower(context, ink, frame) }
            for frame in [SIMD4(158.0, 70.0, 28.0, 30.0), SIMD4(141.0, 86.0, 20.0, 30.0)] { house(context, ink, frame) }
            for frame in [
                SIMD4(162.0, 74.0, 13.0, 34.0), SIMD4(112.0, 88.0, 12.0, 32.0), SIMD4(188.0, 84.0, 14.0, 36.0),
            ] { tower(context, ink, frame) }
            for frame in [
                SIMD4(122.0, 99.0, 26.0, 21.0), SIMD4(100.0, 106.0, 14.0, 14.0), SIMD4(204.0, 98.0, 20.0, 22.0),
                SIMD4(172.0, 100.0, 18.0, 20.0),
            ] { house(context, ink, frame) }
            tower(context, ink, [148, 90, 13, 31])
            context.fill(.middleEastArch([129, 108, 8, 12], rise: 4), with: .color(ink.deep))
            context.middleEastBoxes(clay.light, [[127.4, 105.4, 11.2, 1.4]])
        }

        static let river: NativeCountryDrawing = { context, ink in
            let sand = ink.middleEastSand, green = ink.middleEastGreen
            context.middleEastDatePalm([102, 121], height: 25, lean: -3, ink)
            context.middleEastDatePalm([180, 122], height: 29, lean: 3, ink)
            context.middleEastDatePalm([212, 122], height: 36, lean: -4, ink)
            for (spot, width, height) in [
                (SIMD2(96.0, 122.0), 20.0, 9.0), (SIMD2(118.0, 122.0), 18.0, 7.0), (SIMD2(166.0, 122.0), 24.0, 9.0),
                (SIMD2(196.0, 122.0), 26.0, 10.0), (SIMD2(218.0, 122.0), 20.0, 13.0),
            ] { context.middleEastClump(spot, width: width, height: height, green) }
            context.middleEastMold([
                (sand.shade, [(30, 138), (62, 124.6), (100, 120.4), (150, 121), (234, 119.6), (244, 138)]),
                (sand.base, [(8, 138), (40, 127.4), (84, 124), (130, 124.6), (180, 123.4), (244, 123), (244, 138)]),
                (ink.slope, [(94, 138), (112, 128), (146, 126), (190, 126.4), (240, 125), (240, 138)]),
            ])
            context.middleEastSwell(ink.pale, [[132, 128, 14], [168, 128.8, 16], [198, 127.6, 12]], height: 1.2)
            for (left, width) in [(104.0, 7.0), (116.0, 5.0), (74.0, 5.0), (152.0, 6.0)] {
                context.middleEastMold([
                    (
                        sand.dark,
                        [
                            (left, 130.4), (left + 0.4, 127.6), (left + width * 0.5, 126), (left + width, 127.8),
                            (left + width + 0.4, 130.4),
                        ]
                    ),
                    (
                        sand.light,
                        [(left + 1, 128), (left + width * 0.4, 126.6), (left + width * 0.7, 127.4), (left + 2, 129)]
                    ),
                ])
            }
            context.ground(ink)
        }

        static func donkey(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeMiddleEastDonkey.walk(
                context.middleEastPlaced(8 + 38 * travel, 128.8, scale: 0.98), ink,
                NativeMiddleEastGait(reach: 4.4, lift: 2.6, distance: 38, scale: 0.98, travel: travel))
        }

        private static func granary(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let clay = ink.middleEastClay
            context.middleEastPaint([
                (
                    clay.base,
                    [
                        (161, 44), (162, 28), (165, 28), (165, 25), (169, 25), (169, 29), (173, 29), (173, 26),
                        (176, 27), (177, 46),
                    ]
                ), (clay.dark, [(172, 45), (173, 26), (176, 27), (177, 46)]),
                (clay.base, [(178, 46), (178, 36), (184, 38), (190, 44), (192, 50)]),
            ])
            context.middleEastBoxes(clay.dark, [[164.6, 33, 1.8, 3], [168.6, 33, 1.8, 3]])
        }

        private static func tower(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: SIMD4<Double>) {
            let clay = ink.middleEastClay, left = frame.x, top = frame.y, width = frame.z, foot = top + frame.w,
                split = left + width * 0.66
            context.middleEastPaint([
                (clay.light, [(left + 0.8, top), (split, top), (split + 0.4, foot), (left, foot)]),
                (clay.shade, [(split, top), (left + width - 0.8, top), (left + width, foot), (split + 0.4, foot)]),
            ])
            for (index, place) in [left + 0.4, left + width * 0.34, left + width * 0.68].enumerated() {
                context.middleEastPaint([
                    (
                        index == 2 ? clay.shade : clay.light,
                        [
                            (place, top + 0.4), (place + 0.4, top - 3.4), (place + 1.8, top - 5),
                            (place + 3.2, top - 3.4), (place + 3.6, top + 0.4),
                        ]
                    )
                ])
            }
            context.middleEastBoxes(
                clay.base, [[left + 0.8, top + 1.6, width * 0.62, 1], [left + 0.6, top + 8.4, width * 0.64, 1]])
            context.middleEastBoxes(
                clay.dark, [[split, top + 1.6, width * 0.28, 1], [split, top + 8.4, width * 0.3, 1]])
            for step in 0..<3 {
                let place = left + 1.6 + Double(step) * width * 0.2
                context.middleEastPaint([
                    (
                        clay.shade,
                        [
                            (place, top + 5.4), (place + 1.2, top + 3.2), (place + 2.4, top + 5.4),
                            (place + 1.2, top + 7.6),
                        ]
                    )
                ])
            }
            context.middleEastPaint([
                (
                    clay.dark,
                    [
                        (split + 1, top + 5.4), (split + 2.2, top + 3.2), (split + 3.4, top + 5.4),
                        (split + 2.2, top + 7.6),
                    ]
                )
            ])
            for level in stride(from: top + 12, to: foot - 6, by: 8.4) {
                context.middleEastBoxes(
                    ink.deep, [[left + width * 0.26, level, 1.7, 3.4], [split + 1.4, level, 1.4, 3.4]])
            }
        }

        private static func house(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: SIMD4<Double>) {
            let clay = ink.middleEastClay
            context.middleEastBoxes(clay.base, [frame])
            context.middleEastBoxes(clay.shade, [[frame.x + frame.z * 0.74, frame.y, frame.z * 0.26, frame.w]])
            context.middleEastBoxes(clay.light, [[frame.x - 0.4, frame.y - 0.8, frame.z + 0.8, 1.6]])
            context.middleEastBoxes(clay.shade, [[frame.x, frame.y + 2.6, frame.z * 0.74, 0.9]])
            for left in stride(from: frame.x + 3, to: frame.x + frame.z - 3, by: 5.6) {
                context.middleEastBoxes(ink.deep, [[left, frame.y + 5, 1.8, 3]])
            }
        }
    }

    enum NativeMiddleEastDonkey {
        static func walk(_ context: GraphicsContext, _ ink: NativeCountryInk, _ gait: NativeMiddleEastGait) {
            let coat = ink.ridge.mix(with: ink.stone, by: 0.18), far = ink.ridge.mix(with: ink.deep, by: 0.4),
                nod = sin(gait.phase * 4 * .pi) * 0.6
            limb(context, ink, ([7.6, -14], true), gait.foot(0.5), far)
            limb(context, ink, ([23.4, -13.6], false), gait.foot(0.75), far)
            context.middleEastLine(coat, 1.3, [(3, -19), (0.4, -14), (0.6, -8)])
            context.middleEastMold([
                (ink.deep, [(-0.6, -9.4), (1.8, -9.4), (1.6, -4.4), (0, -4)]),
                (
                    coat,
                    [
                        (2, -17), (4.4, -21.4), (12, -22), (20, -21.4), (25, -23), (28.4, -18), (26, -12.6), (18, -11),
                        (9, -11.6), (3.4, -12.6),
                    ]
                ),
                (ink.pale, [(8, -11.8), (16, -12.6), (23, -12.2), (18, -10.8), (11, -11)]),
                (coat, [(21, -21), (27, -28), (32, -31.4 + nod), (33.6, -26 + nod), (30, -20), (26.6, -14)]),
                (ink.deep, [(20.6, -21.6), (26, -28.6), (30, -31.6 + nod), (28.4, -27.6), (24, -21.4)]),
            ])
            limb(context, ink, ([6.4, -14.4], true), gait.foot(0), coat)
            limb(context, ink, ([22.4, -14], false), gait.foot(0.25), coat)
            baskets(context, ink)
            head(context.middleEastPlaced(30, -29 + nod), ink, coat)
        }

        private static func limb(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ joint: (SIMD2<Double>, Bool), _ step: SIMD2<Double>,
            _ color: Color
        ) {
            let (hip, hind) = joint
            context.middleEastLimb(
                NativeMiddleEastLimb(
                    hip: hip, upper: 7, lower: 7.8, width: hind ? [6, 2.6, 1.8] : [4.4, 2.4, 1.8], hind: hind), step,
                color, shin: color.mix(with: ink.pale, by: 0.24), hoof: ink.deep)
        }

        private static func baskets(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let green = ink.middleEastGreen, sand = ink.middleEastSand
            context.middleEastPaint([(ink.roof, [(8, -22.6), (21, -22.4), (21.6, -18), (7.6, -18.4)])])
            context.middleEastMold([
                (green.shade, [(8, -20), (9, -26), (13, -28.6), (18, -27.4), (21, -23), (20.6, -19.6)]),
                (green.light, [(9.6, -22), (11, -26), (14, -27.4), (15.4, -24.6), (12, -22.4)]),
            ])
            context.middleEastInside(
                .middleEastSmooth([(8, -21), (20.8, -21), (20, -14), (17.6, -10.6), (11.2, -10.6), (8.8, -14)]),
                sand.base
            ) { inner in
                for level in [-18.4, -15.4, -12.4] { inner.middleEastBoxes(sand.dark, [[6, level, 16, 0.9]]) }
                inner.middleEastBoxes(sand.shade, [[16.4, -22, 6, 13]])
                inner.middleEastBoxes(ink.roof, [[6, -21, 16, 1.4]])
            }
        }

        private static func head(_ place: GraphicsContext, _ ink: NativeCountryInk, _ coat: Color) {
            place.middleEastMold([
                (ink.deep, [(1.4, -1), (2.8, -9), (5, -12), (5.4, -7), (4, -0.6)]),
                (coat, [(-1.6, -0.6), (-3.4, -8), (-2, -12.4), (0.8, -8), (1.8, -1)]),
                (
                    coat,
                    [(-2, 0), (1, -2.4), (5, -1.4), (8.6, 3), (11.6, 7), (10.6, 9.6), (7.4, 9.4), (3, 6.4), (-1, 6)]
                ), (ink.pale, [(8, 5), (10.4, 5.4), (12, 7.6), (10.6, 9.8), (7.4, 9.4)]),
            ])
            place.disc(CGPoint(x: 4.2, y: 1.6), 1.3, ink.pale)
            place.disc(CGPoint(x: 4.5, y: 1.8), 0.8, ink.deep)
            place.disc(CGPoint(x: 10.6, y: 7.2), 0.5, ink.deep)
            place.middleEastLine(ink.accent, 0.9, [(7.4, 2.2), (5.4, 5), (4.6, 7.4)])
        }
    }
#endif
