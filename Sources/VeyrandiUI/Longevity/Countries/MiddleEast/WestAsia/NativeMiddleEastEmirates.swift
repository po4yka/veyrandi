#if os(iOS)
    import SwiftUI

    enum NativeEmiratesScene {
        static let quarter: NativeCountryDrawing = { context, ink in
            let back = ink.middleEastChalk
            for (left, top, width) in [
                (82.0, 82.0, 26.0), (110.0, 76.0, 30.0), (150.0, 70.0, 22.0), (180.0, 78.0, 40.0),
            ] {
                context.middleEastBoxes(back.base, [[left, top, width * 0.66, 50]])
                context.middleEastBoxes(back.shade, [[left + width * 0.66, top, width * 0.34, 50]])
                context.middleEastBoxes(
                    back.dark,
                    [[left + 4, top + 7, 2, 5], [left + 9, top + 7, 2, 5], [left - 1, top, width + 1, 1.4]])
            }
            for (left, top) in [(92.0, 62.0), (160.0, 46.0)] {
                context.middleEastBoxes(back.base, [[left, top, 8, 30]])
                context.middleEastBoxes(back.shade, [[left + 8, top, 5, 30], [left - 1, top - 1.4, 15, 1.8]])
                context.middleEastBoxes(
                    back.dark,
                    [[left + 1.6, top + 3, 1.8, 10], [left + 4.8, top + 3, 1.8, 10], [left + 9.4, top + 3, 1.8, 10]])
            }
            context.middleEastDatePalm([80, 120], height: 38, lean: -3, ink)
        }

        static let towers: NativeCountryDrawing = { context, ink in
            let tone = ink.middleEastSand
            house(context, ink)
            tower(
                context, ink, NativeMiddleEastFace(left: [116, 48, 92], right: [131, 44, 94]),
                NativeMiddleEastFace(left: [131, 44, 94], right: [142, 48, 92]))
            tower(
                context, ink, NativeMiddleEastFace(left: [172, 23, 90], right: [193, 18, 92]),
                NativeMiddleEastFace(left: [193, 18, 92], right: [208, 23, 90]))
        }

        static let creek: NativeCountryDrawing = { context, ink in
            let tone = ink.middleEastSand
            context.middleEastPaint([
                (tone.shade, [(64, 122), (76, 116.4), (222, 116.4), (222, 121)]),
                (tone.dark, [(64, 122), (222, 121), (222, 123.4), (66, 123.4)]),
            ])
            context.middleEastSea(top: 121.4, from: 8, ink)
            for post in stride(from: 100.0, to: 220, by: 17) {
                context.middleEastBoxes(ink.deep, [[post, 114.6, 1.8, 10]])
                context.middleEastBoxes(tone.light, [[post, 114.6, 1.8, 1.4]])
            }
            context.middleEastSwell(ink.slope, [[60, 126, 16], [104, 127.6, 18], [150, 126.4, 20], [194, 128, 16]])
            context.middleEastSwell(ink.pale, [[84, 128, 9], [132, 128.6, 10], [178, 127.8, 9]], height: 1.1)
            context.middleEastDatePalm([213, 117], height: 38, lean: 2, ink)
            context.ground(ink)
        }

        static func abra(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 8 + 52 * travel, bob = sin(travel * 13) * 0.5
            context.middleEastWake([left + 2, 128], travel: travel, ink)
            let place = context.middleEastPlaced(left, 128 + bob)
            for post in [8.0, 17.0, 26.0, 34.0] {
                place.middleEastBoxes(ink.deep, [[post, -18.6 - post * 0.05, 1, 12]])
            }
            place.middleEastPaint([
                (ink.pale, [(4, -19), (38, -21.4), (39, -19.2), (4.6, -16.8)]),
                (ink.stone, [(4.6, -16.8), (39, -19.2), (38.6, -18), (5, -15.6)]),
            ])
            place.middleEastBoxes(ink.roof, [[12, -11.4, 18, 1.4]])
            place.middleEastBoxes(ink.stone, [[13, -10, 16, 3.4]])
            let hull = Path.middleEastSmooth([
                (-0.6, -10.6), (4, -7.4), (14, -6), (28, -6.2), (38, -8.2), (43.6, -12.6), (42, -6.4), (36, -1),
                (22, 0.4), (7, 0), (1.4, -4),
            ])
            place.middleEastInside(hull, ink.middleEastClay.dark) { inner in
                inner.middleEastLine(
                    ink.middleEastSand.base, 1.8, [(-1, -10), (4, -7), (14, -5.6), (28, -5.8), (38, -7.8), (44, -12.4)])
                inner.middleEastLine(ink.roof, 0.9, [(0, -5), (12, -2.8), (28, -2.8), (40, -5.8)])
            }
            for ring in [11.0, 21.4, 31.6] {
                place.disc(CGPoint(x: ring, y: -4.4), 2, ink.accent)
                place.disc(CGPoint(x: ring, y: -4.4), 0.9, ink.pale)
            }
            place.middleEastSwell(ink.pale, [[33, 0.8, 12]], height: 2.2)
        }

        private static func house(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let tone = ink.middleEastSand
            let low = NativeMiddleEastFace(left: [98, 95, 118], right: [150, 91, 118])
            let tall = NativeMiddleEastFace(left: [150, 82, 118], right: [222, 87, 118])
            for (face, wall, shade, count) in [(low, tone.light, tone.base, 9), (tall, tone.base, tone.shade, 12)] {
                context.fill(face.arches([0, -0.13, 1, 0.16], count: count, fill: 0.66, rise: 0.1), with: .color(wall))
                context.fill(face.box([0, 0, 1, 1]), with: .color(wall))
                context.fill(face.box([0, 0.06, 1, 0.05]), with: .color(shade))
                context.fill(face.box([0, 0.86, 1, 0.14]), with: .color(shade))
            }
            context.fill(low.arches([0.06, 0.24, 0.42, 0.42], count: 3, fill: 0.5, rise: 0.14), with: .color(ink.deep))
            context.fill(low.boxes([[0.13, 0.34, 0.28, 0.03], [0.05, 0.66, 0.44, 0.04]]), with: .color(tone.light))
            context.fill(low.box([0.62, 0.3, 0.24, 0.7]), with: .color(tone.shade))
            context.fill(low.box([0.65, 0.36, 0.18, 0.64]), with: .color(ink.middleEastClay.dark))
            context.fill(low.boxes([[0.735, 0.36, 0.015, 0.64], [0.65, 0.55, 0.18, 0.02]]), with: .color(tone.base))
            for start in [0.04, 0.24, 0.78] {
                context.fill(tall.arch([start, 0.26, 0.15, 0.42], rise: 0.12), with: .color(tone.light))
                context.fill(tall.arch([start + 0.025, 0.32, 0.1, 0.36], rise: 0.09), with: .color(ink.deep))
                context.fill(
                    tall.boxes([[start + 0.07, 0.32, 0.012, 0.36], [start + 0.025, 0.5, 0.1, 0.02]]),
                    with: .color(tone.base))
            }
            context.fill(tall.arch([0.48, 0.3, 0.2, 0.7], rise: 0.14), with: .color(tone.light))
            context.fill(tall.arch([0.51, 0.38, 0.14, 0.62], rise: 0.1), with: .color(ink.middleEastClay.shade))
            context.fill(tall.box([0.575, 0.38, 0.01, 0.62]), with: .color(ink.deep))
        }

        private static func tower(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ front: NativeMiddleEastFace,
            _ side: NativeMiddleEastFace
        ) {
            let tone = ink.middleEastSand
            for (face, wall, trim, bays) in [(front, tone.light, tone.base, 4), (side, tone.shade, tone.dark, 3)] {
                context.fill(face.box([0, 0, 1, 1]), with: .color(wall))
                context.fill(
                    face.arches([0.08, 0.09, 0.84, 0.42], count: bays, fill: 0.62, rise: 0.05), with: .color(ink.deep))
                context.fill(face.boxes([[0.08, 0.27, 0.84, 0.02], [0, 0.55, 1, 0.035]]), with: .color(trim))
                context.fill(
                    face.arches([0.08, 0.63, 0.84, 0.17], count: bays, fill: 0.6, rise: 0.05), with: .color(trim))
                context.fill(face.box([-0.04, -0.03, 1.08, 0.05]), with: .color(trim))
                context.fill(
                    face.arches([0, -0.1, 1, 0.08], count: bays + 1, fill: 0.5, rise: 0.04), with: .color(wall))
            }
            for level in [0.33, 0.59] {
                for (face, part, reach) in [
                    (front, 0.14, -3.6), (front, 0.5, -3.6), (front, 0.86, -3.6), (side, 0.34, 3.6), (side, 0.8, 3.6),
                ] {
                    let spot = face.spot(part, level)
                    context.middleEastLine(ink.middleEastClay.dark, 1.1, [spot, (spot.0 + reach, spot.1 + 1.2)])
                }
            }
        }
    }
#endif
