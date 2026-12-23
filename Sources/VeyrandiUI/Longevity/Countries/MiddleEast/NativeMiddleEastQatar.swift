#if os(iOS)
    import SwiftUI

    enum NativeQatarScene {
        static let desert: NativeCountryDrawing = { context, ink in
            context.middleEastMold([
                (ink.haze, [(30, 136), (58, 116), (92, 107), (140, 104), (190, 106), (232, 103), (240, 136)]),
                (ink.stone, [(48, 138), (76, 119), (112, 113), (168, 112), (232, 110), (240, 138)]),
            ])
        }

        static let fort: NativeCountryDrawing = { context, ink in
            let tone = ink.middleEastSand,
                inner = NativeMiddleEastTone(
                    light: tone.base, base: tone.shade, shade: tone.shade, dark: tone.dark)
            keep(context, [168, 58, 16, 50], windows: 3, inner, ink)
            curtain(context, ink)
            keep(context, [97, 70, 16, 45], windows: 3, tone, ink)
            keep(context, [130, 45, 33, 74], windows: 5, tone, ink)
            gatehouse(context, ink)
        }

        static let sand: NativeCountryDrawing = { context, ink in
            let tone = ink.middleEastSand
            context.middleEastMold([
                (tone.shade, [(60, 136), (84, 117), (120, 119), (164, 114), (204, 117), (236, 113), (240, 138)]),
                (
                    tone.base,
                    [(16, 137), (44, 125), (78, 117.6), (116, 122), (150, 120), (190, 124), (238, 119), (240, 138)]
                ),
                (tone.light, [(30, 134), (52, 123.6), (78, 118), (100, 121), (84, 125), (58, 129)]),
            ])
            for (line, part) in [(126.0, 0.0), (123.4, 26.0)] {
                context.middleEastSwell(
                    tone.shade,
                    [[118 + part, line, 26], [152 + part, line + 1.6, 22], [186, line - 0.4 + part * 0.1, 26]],
                    height: 1.2)
            }
            for (center, size) in [(136.0, 1.0), (196.0, 1.3), (209.0, 0.9)] {
                tuft(context.middleEastPlaced(center, 129.6, scale: size), ink)
            }
            context.middleEastMold([
                (tone.dark, [(166, 130), (168, 125.6), (173, 125), (178, 127), (180, 130)]),
                (tone.shade, [(168, 128), (169.4, 126.2), (173, 125.6), (174, 127.4)]),
            ])
            context.ground(ink)
        }

        static func oryx(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeMiddleEastAntelopes.oryx(
                context.middleEastPlaced(12 + 36 * travel, 128.6, scale: 0.94), ink,
                NativeMiddleEastGait(reach: 4.4, lift: 2.4, distance: 36, scale: 0.94, travel: travel))
        }

        private static func tuft(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let green = ink.middleEastGreen
            context.middleEastPaint([
                (
                    green.shade,
                    [(-3, 0), (-6, -5), (-1.6, -2.4), (-2, -8), (0.4, -2.6), (3, -7.4), (2.2, -2), (6, -4.4), (3, 0)]
                ),
                (green.light, [(-1.4, 0), (-3.4, -5.8), (-0.2, -1.6), (1.2, -5.4), (1.2, 0)]),
            ])
        }

        private static func keep(
            _ context: GraphicsContext, _ frame: SIMD4<Double>, windows: Int, _ tone: NativeMiddleEastTone,
            _ ink: NativeCountryInk
        ) {
            let width = frame.z, tall = width * 0.2
            let rim = CGRect(x: frame.x - width / 2, y: frame.y - width * 0.09, width: width, height: width * 0.18)
            context.middleEastRing(
                [frame.x, frame.y - width * 0.16, width * 0.92, tall * 0.8], count: windows + 2,
                NativeMiddleEastTone(light: tone.shade, base: tone.shade, shade: tone.dark, dark: tone.dark))
            context.fill(Path(ellipseIn: rim), with: .color(tone.dark))
            context.middleEastRound(frame, flare: width * 0.09, tone)
            context.middleEastRing([frame.x, frame.y + 0.6, width, tall], count: windows + 4, tone)
            for index in 0..<windows {
                let angle = Double.pi * (Double(index) + 0.5) / Double(windows), wide = width * 0.07 * sin(angle)
                let center = frame.x - cos(angle) * width / 2, top = frame.y + width * 0.26 + sin(angle) * width * 0.09
                context.fill(
                    .middleEastArch([center - wide, top, wide * 2, width * 0.16], rise: wide), with: .color(ink.deep))
            }
            let box = width * 0.17, top = frame.y + width * 0.54
            context.middleEastPaint([
                (
                    tone.light,
                    [
                        (frame.x - box, top), (frame.x + box * 0.6, top), (frame.x + box * 0.6, top + box * 1.8),
                        (frame.x - box, top + box * 1.8),
                    ]
                ),
                (
                    tone.dark,
                    [
                        (frame.x + box * 0.6, top), (frame.x + box, top - 0.4), (frame.x + box, top + box * 1.6),
                        (frame.x + box * 0.6, top + box * 1.8),
                    ]
                ),
                (
                    ink.deep,
                    [
                        (frame.x - box, top + box * 1.8), (frame.x + box * 0.6, top + box * 1.8),
                        (frame.x + box, top + box * 1.6), (frame.x + box * 0.7, top + box * 2.2),
                        (frame.x - box * 0.7, top + box * 2.2),
                    ]
                ),
            ])
        }

        private static func curtain(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let tone = ink.middleEastSand
            let west = NativeMiddleEastFace(left: [100, 80, 115], right: [118, 75, 119])
            let south = NativeMiddleEastFace(left: [141, 74, 120], right: [192, 78, 117])
            for (face, wall, trim, count) in [(west, tone.light, tone.base, 4), (south, tone.base, tone.shade, 10)] {
                context.fill(face.arches([0, -0.09, 1, 0.1], count: count, fill: 0.72, rise: 0.06), with: .color(wall))
                context.fill(face.box([0, 0, 1, 1]), with: .color(wall))
                context.fill(face.box([0, 0.12, 1, 0.035]), with: .color(trim))
                context.fill(
                    face.boxes(
                        (0..<count).map { [(Double($0) + 0.38) / Double(count), 0.22, 0.24 / Double(count), 0.1] }),
                    with: .color(ink.deep))
            }
            context.fill(
                south.shape([(0, 1), (0, 0.78), (0.18, 0.7), (0.32, 0.8), (0.52, 0.74), (0.7, 0.84), (1, 0.76), (1, 1)]
                ),
                with: .color(tone.shade))
            context.fill(
                south.boxes([[0.2, 0.46, 0.09, 0.05], [0.44, 0.56, 0.07, 0.045], [0.33, 0.4, 0.05, 0.04]]),
                with: .color(tone.shade))
            context.fill(south.arch([0.72, 0.5, 0.2, 0.5], rise: 0.13), with: .color(tone.light))
            context.fill(south.arch([0.76, 0.58, 0.12, 0.42], rise: 0.09), with: .color(ink.deep))
        }

        private static func gatehouse(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let tone = ink.middleEastSand
            let front = NativeMiddleEastFace(left: [189, 50, 119], right: [214, 50, 118])
            let side = NativeMiddleEastFace(left: [214, 50, 118], right: [224, 53, 116])
            for (face, wall, count) in [(front, tone.light, 5), (side, tone.shade, 2)] {
                context.fill(face.box([0, 0, 1, 1]), with: .color(wall))
                for index in 0..<count {
                    let start = Double(index) / Double(count), step = 1 / Double(count)
                    context.fill(
                        face.shape([
                            (start, 0.01), (start, -0.05), (start + step * 0.22, -0.05), (start + step * 0.22, -0.09),
                            (start + step * 0.5, -0.13), (start + step * 0.78, -0.09), (start + step * 0.78, -0.05),
                            (start + step, -0.05), (start + step, 0.01),
                        ]), with: .color(wall))
                }
                context.fill(face.box([0, 0.3, 1, 0.022]), with: .color(tone.dark))
            }
            context.fill(front.arches([0.06, 0.1, 0.88, 0.1], count: 4, fill: 0.4, rise: 0.03), with: .color(ink.deep))
            context.fill(
                front.arches([0.12, 0.42, 0.76, 0.1], count: 3, fill: 0.34, rise: 0.03), with: .color(ink.deep))
            context.fill(front.box([0.34, 0.235, 0.32, 0.13]), with: .color(tone.base))
            context.fill(
                front.boxes([[0.34, 0.365, 0.08, 0.02], [0.46, 0.365, 0.08, 0.02], [0.58, 0.365, 0.08, 0.02]]),
                with: .color(ink.deep))
            context.fill(
                front.shape([(0, 1), (0, 0.86), (0.3, 0.8), (0.6, 0.88), (1, 0.82), (1, 1)]), with: .color(tone.base))
            context.fill(front.boxes([[0.16, 0.64, 0.16, 0.03], [0.56, 0.7, 0.2, 0.03]]), with: .color(tone.base))
        }
    }
#endif
