#if os(iOS)
    import SwiftUI

    enum NativeSudanScene {
        static let dunes: NativeCountryDrawing = { context, ink in
            let peaks: [(SIMD2<Double>, Double, Double)] = [
                ([108, 74], 15, 36), ([150, 62], 18, 46), ([192, 58], 19, 48),
            ]
            for (tip, half, height) in peaks { pyramid(context, haze(ink), tip, [half, height, 0.3, 7]) }
            context.middleEastMold([
                (
                    ink.middleEastSand.light,
                    [(48, 138), (74, 118), (100, 105), (136, 101), (180, 96), (234, 94), (244, 138)]
                )
            ])
        }

        static let pyramids: NativeCountryDrawing = { context, ink in
            let tone = stone(ink)
            pyramid(context, tone, [212, 44], [23, 72, 0.26, 13])
            pyramid(context, tone, [126, 62], [21, 58, 0.24, 11], broken: true)
            pyramid(context, tone, [170, 18], [31, 102, 0.24, 17])
            chapel(context, ink, [140, 122], size: 1.12)
            chapel(context, ink, [112, 121], size: 0.72)
            chapel(context, ink, [191, 118], size: 0.74)
        }

        static let sand: NativeCountryDrawing = { context, ink in
            let sand = ink.middleEastSand, tone = stone(ink)
            context.middleEastMold([
                (sand.shade, [(30, 138), (60, 125), (96, 120.4), (136, 122.4), (176, 119), (234, 116), (244, 138)]),
                (sand.base, [(4, 138), (36, 127.4), (80, 123), (124, 125.4), (170, 122.6), (244, 120), (244, 138)]),
                (sand.light, [(22, 134), (50, 126.8), (82, 124.2), (112, 126), (90, 128), (54, 130.4)]),
            ])
            context.middleEastSwell(sand.shade, [[92, 128.4, 24], [138, 128, 26], [180, 126.6, 26]], height: 1.2)
            for (left, top, width) in [
                (154.0, 121.0, 7.0), (163.0, 122.6, 6.0), (118.0, 123.6, 6.0), (204.0, 121.0, 8.0),
            ] {
                context.middleEastPaint([
                    (
                        tone.light,
                        [(left, top), (left + 1.4, top - 1.6), (left + width + 1.4, top - 1.6), (left + width, top)]
                    ), (tone.shade, [(left, top), (left + width, top), (left + width, top + 3.8), (left, top + 3.8)]),
                    (
                        tone.dark,
                        [
                            (left + width, top), (left + width + 1.4, top - 1.6), (left + width + 1.4, top + 2.2),
                            (left + width, top + 3.8),
                        ]
                    ),
                ])
            }
            for (place, size) in [(100.0, 9.0), (148.0, 8.0), (216.0, 11.0)] {
                context.middleEastClump([place, 130], width: size, height: size * 0.5, ink.middleEastGreen)
            }
            context.ground(ink)
        }

        static func caravan(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 22 * travel - 1
            context.middleEastLine(
                ink.middleEastClay.dark, 0.8, [(left + 25, 106), (left + 32, 112), (left + 39, 112.6)])
            for (shift, lag) in [(0.0, 0.0), (36.0, 0.24)] {
                var gait = NativeMiddleEastGait(reach: 5.6, lift: 2.8, distance: 22, scale: 0.7, travel: travel)
                gait.phase += lag
                NativeMiddleEastCamel.walk(context.middleEastPlaced(left + shift, 129, scale: 0.7), ink, gait)
            }
        }

        private static func stone(_ ink: NativeCountryInk) -> NativeMiddleEastTone {
            let sand = ink.middleEastSand, clay = ink.middleEastClay
            return NativeMiddleEastTone(
                light: sand.base.mix(with: ink.roof, by: 0.2), base: sand.shade.mix(with: ink.roof, by: 0.34),
                shade: clay.shade.mix(with: ink.stone, by: 0.12), dark: clay.dark)
        }

        private static func haze(_ ink: NativeCountryInk) -> NativeMiddleEastTone {
            NativeMiddleEastTone(light: ink.pale, base: ink.haze, shade: ink.stone, dark: ink.slope)
        }

        private static func pyramid(
            _ context: GraphicsContext, _ tone: NativeMiddleEastTone, _ tip: SIMD2<Double>, _ size: SIMD4<Double>,
            broken: Bool = false
        ) {
            let courses = Int(size.w), step = size.y / size.w, first = broken ? 3 : 0
            for index in first..<courses {
                let half = size.x * (Double(index) + 1.2) / Double(courses), top = tip.y + step * Double(index),
                    ridge = tip.x + half * size.z
                let slip = broken && index == first ? half * 0.5 : 0
                context.middleEastBoxes(
                    tone.light, [[tip.x - half + slip, top, ridge - tip.x + half - slip, step + 0.3]])
                context.middleEastBoxes(tone.shade, [[ridge, top, tip.x + half - ridge, step + 0.3]])
                context.middleEastBoxes(
                    tone.base, [[tip.x - half + slip, top + step * 0.72, ridge - tip.x + half - slip, step * 0.28]])
                context.middleEastBoxes(tone.dark, [[ridge, top + step * 0.72, tip.x + half - ridge, step * 0.28]])
                guard index % 2 == 1 else { continue }
                let joint = tip.x - half * (index % 4 == 1 ? 0.5 : 0.1)
                context.middleEastBoxes(tone.base, [[joint, top, 0.8, step]])
            }
        }

        private static func chapel(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ spot: SIMD2<Double>, size: Double
        ) {
            let sand = ink.middleEastSand, place = context.middleEastPlaced(spot.x, spot.y, scale: size)
            place.middleEastPaint([
                (sand.dark, [(14, -13), (24, -14.6), (24, 0), (14, 0)]),
                (sand.shade, [(13, -14.6), (24, -16.4), (24, -14.4), (13, -12.6)]),
            ])
            for left in [-14.0, 3] {
                place.middleEastPaint([
                    (sand.base, [(left + 1.2, -21), (left + 10, -21), (left + 11.4, 0), (left, 0)]),
                    (sand.shade, [(left + 7.6, -21), (left + 10, -21), (left + 11.4, 0), (left + 8, 0)]),
                    (sand.light, [(left + 0.4, -23.4), (left + 10.8, -23.4), (left + 10, -21), (left + 1.2, -21)]),
                ])
                place.middleEastBoxes(
                    sand.dark, [[left + 3, -17, 1.2, 5.4], [left + 5.2, -17, 1.2, 5.4], [left + 2.6, -9, 4.4, 1]])
            }
            place.middleEastPaint([
                (sand.shade, [(-3, -16), (3.6, -16), (3.6, 0), (-3, 0)]),
                (sand.light, [(-3.6, -17.4), (4.2, -17.4), (4.2, -15.4), (-3.6, -15.4)]),
                (ink.deep, [(-1.8, -13), (2.4, -13), (2.6, 0), (-2, 0)]),
            ])
        }
    }
#endif
