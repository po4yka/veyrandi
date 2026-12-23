#if os(iOS)
    import SwiftUI

    enum NativeLibyaScene {
        static let coast: NativeCountryDrawing = { context, ink in
            context.middleEastMold([
                (ink.mid, [(52, 138), (76, 104), (108, 99), (160, 98), (236, 98), (244, 138)]),
                (ink.slope, [(60, 138), (84, 107.4), (124, 103), (236, 101.6), (244, 138)]),
            ])
            context.middleEastSwell(ink.pale, [[92, 103.6, 12], [203, 101.4, 14]], height: 1)
            pine(context, [103, 121], height: 52, ink)
            pine(context, [211, 118], height: 54, ink)
        }

        static let arch: NativeCountryDrawing = { context, ink in
            let tone = ink.middleEastSand
            context.middleEastMold([
                (tone.shade, [(52, 138), (76, 119), (110, 113.6), (170, 115), (234, 112), (244, 138)])
            ])
            let west = NativeMiddleEastFace(left: [116, 37, 115], right: [155, 30, 121])
            let south = NativeMiddleEastFace(left: [155, 30, 121], right: [204, 37, 114.6])
            context.middleEastPaint([
                (tone.shade, [(122, 36), (155, 26.6), (198, 36), (155, 34)]),
                (tone.dark, [(111, 119.6), (113, 115), (155, 121.4), (207, 114.6), (210, 119), (155, 127)]),
                (tone.base, [(111, 119.6), (155, 127), (155, 130), (111, 122)]),
                (tone.shade, [(155, 127), (210, 119), (210, 121.4), (155, 130)]),
            ])
            front(
                context, west, ink,
                NativeMiddleEastTone(
                    light: tone.light.mix(with: ink.pale, by: 0.5), base: tone.light, shade: tone.base, dark: tone.shade
                ))
            front(
                context, south, ink,
                NativeMiddleEastTone(light: tone.light, base: tone.base, shade: tone.shade, dark: tone.dark))
        }

        static let ruins: NativeCountryDrawing = { context, ink in
            let tone = ink.middleEastSand
            for (left, tall) in [(87.0, 27.0), (98.0, 34.0)] {
                column(context.middleEastPlaced(left, 124), height: tall, tone)
            }
            context.middleEastPaint([
                (tone.light, [(82, 97), (102, 88), (103, 91), (82.6, 100)]),
                (tone.shade, [(82.6, 100), (103, 91), (103, 92.6), (83, 101.6)]),
            ])
            context.middleEastMold([
                (tone.base, [(14, 138), (40, 125.4), (72, 121.4), (120, 125.6), (168, 126), (236, 121), (244, 138)]),
                (tone.light, [(30, 133), (52, 125), (80, 122.6), (108, 126), (84, 127.6), (56, 129.6)]),
            ])
            context.middleEastPaint([
                (tone.shade, [(186, 129.6), (187, 123.6), (199, 121.6), (201, 129.6)]),
                (tone.light, [(187, 123.6), (190, 121), (202, 119.4), (199, 121.6)]),
                (tone.dark, [(199, 121.6), (202, 119.4), (204, 129.6), (201, 129.6)]),
                (tone.dark, [(206, 129.6), (206, 125), (216, 126), (216, 129.6)]),
                (tone.base, [(206, 125), (208, 123.4), (218, 124.4), (216, 126)]),
            ])
            context.middleEastClump([172, 130], width: 13, height: 7, ink.middleEastGreen)
            context.middleEastClump([128, 130], width: 10, height: 5.6, ink.middleEastGreen)
            context.ground(ink)
        }

        static func horse(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeMiddleEastHorse.gallop(
                context.middleEastPlaced(13 + 28 * travel, 129, scale: 0.86), ink,
                NativeMiddleEastGait(reach: 7.4, lift: 6, stance: 0.5, distance: 28, scale: 0.86, travel: travel))
        }

        private static func front(
            _ context: GraphicsContext, _ face: NativeMiddleEastFace, _ ink: NativeCountryInk,
            _ tone: NativeMiddleEastTone
        ) {
            context.fill(face.box([0, 0, 1, 1]), with: .color(tone.base))
            context.fill(face.box([0, 0.07, 1, 0.13]), with: .color(tone.shade))
            context.fill(
                face.arches([0.03, 0.085, 0.94, 0.1], count: 8, fill: 0.62, rise: 0.045), with: .color(tone.light))
            context.fill(face.boxes([[0, 0.4, 0.13, 0.55], [0.87, 0.4, 0.13, 0.55]]), with: .color(tone.light))
            for level in stride(from: 0.44, to: 0.92, by: 0.08) {
                context.fill(
                    face.boxes([[0.03, level, 0.07, 0.045], [0.9, level, 0.07, 0.045]]), with: .color(tone.shade))
            }
            context.fill(face.arch([0.26, 0.4, 0.48, 0.56], rise: 0.2), with: .color(tone.light))
            context.middleEastInside(face.arch([0.3, 0.44, 0.4, 0.52], rise: 0.17), ink.ridge) { inner in
                inner.fill(face.box([0.28, 0.3, 0.09, 0.7]), with: .color(tone.dark))
                inner.fill(face.arch([0.43, 0.53, 0.2, 0.5], rise: 0.09), with: .color(ink.pale))
            }
            context.fill(
                face.boxes([[-0.02, 0.2, 1.04, 0.035], [-0.02, 0.34, 1.04, 0.03]]), with: .color(tone.light))
            context.fill(
                face.boxes([[-0.02, 0.235, 1.04, 0.014], [-0.02, 0.37, 1.04, 0.014]]), with: .color(tone.dark))
            for (outer, inner) in [(0.08, 0.38), (0.92, 0.62)] {
                context.fill(face.shape([(outer, 0.345), (outer, 0.12), (inner, 0.345)]), with: .color(tone.light))
                context.fill(
                    face.shape([
                        (outer + (inner - outer) * 0.12, 0.33), (outer + (inner - outer) * 0.12, 0.27),
                        (outer + (inner - outer) * 0.42, 0.33),
                    ]), with: .color(tone.shade))
            }
            for center in [0.195, 0.805] {
                context.fill(
                    face.shape([
                        (center - 0.06, 0.385), (center + 0.06, 0.385), (center + 0.035, 0.44), (center + 0.035, 0.84),
                        (center + 0.06, 0.86), (center + 0.06, 0.97), (center - 0.06, 0.97), (center - 0.06, 0.86),
                        (center - 0.035, 0.84), (center - 0.035, 0.44),
                    ]), with: .color(tone.light))
                context.fill(face.box([center + 0.01, 0.44, 0.028, 0.4]), with: .color(tone.shade))
                context.fill(
                    face.boxes([[center - 0.05, 0.43, 0.1, 0.012], [center - 0.06, 0.855, 0.12, 0.012]]),
                    with: .color(tone.dark))
            }
            context.fill(face.box([-0.03, -0.02, 1.06, 0.045]), with: .color(tone.light))
            context.fill(face.box([-0.03, 0.025, 1.06, 0.016]), with: .color(tone.dark))
        }

        private static func column(_ context: GraphicsContext, height: Double, _ tone: NativeMiddleEastTone) {
            context.middleEastBoxes(tone.base, [[-2.4, -height, 4.8, height], [-3.6, -2.6, 7.2, 2.6]])
            context.middleEastBoxes(tone.shade, [[0.8, -height, 1.6, height], [1.4, -2.6, 2.2, 2.6]])
            context.middleEastPaint([
                (tone.light, [(-2.4, -height + 3), (-3.6, -height - 1), (3.6, -height - 1), (2.4, -height + 3)])
            ])
        }

        private static func pine(
            _ context: GraphicsContext, _ base: SIMD2<Double>, height: Double, _ ink: NativeCountryInk
        ) {
            context.middleEastLine(
                ink.ridge, height * 0.05,
                [(base.x, base.y), (base.x + 1, base.y - height * 0.4), (base.x - 0.6, base.y - height * 0.74)])
            context.middleEastLine(
                ink.ridge, 1.1,
                [(base.x + 0.6, base.y - height * 0.44), (base.x + height * 0.16, base.y - height * 0.7)])
            context.middleEastClump(
                [base.x, base.y - height * 0.6], width: height * 0.72, height: height * 0.4, ink.middleEastGreen)
        }
    }
#endif
