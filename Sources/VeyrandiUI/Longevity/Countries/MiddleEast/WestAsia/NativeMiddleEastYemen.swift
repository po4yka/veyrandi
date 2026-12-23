#if os(iOS)
    import SwiftUI

    enum NativeYemenScene {
        static let valley: NativeCountryDrawing = { context, ink in
            let mesa = Path.polygon([
                (52, 134), (70, 112), (76, 100), (88, 98), (94, 84), (112, 80), (122, 84), (150, 78), (196, 80),
                (202, 66), (224, 62), (224, 134),
            ])
            context.middleEastInside(mesa, ink.haze) { inner in
                inner.middleEastPaint([
                    (ink.stone, [(94, 84), (112, 80), (122, 84), (118, 100), (124, 134), (100, 134), (104, 104)]),
                    (ink.stone, [(202, 66), (224, 62), (224, 134), (206, 134), (210, 96)]),
                    (ink.stone, [(76, 100), (88, 98), (84, 116), (88, 134), (70, 134)]),
                ])
                for level in [92.0, 106, 117] {
                    inner.middleEastLine(
                        ink.slope, 0.9, [(50, level + 2), (90, level), (130, level + 1), (224, level - 2)])
                }
            }
        }

        static let palace: NativeCountryDrawing = { context, ink in
            pillar(context, ink)
            storey(context, ink, [122, 52, 30, 37], floors: [57, 73], bays: 3)
            storey(context, ink, [184, 48, 26, 41], floors: [53, 69], bays: 2)
            storey(context, ink, [144, 14, 46, 77], floors: [20, 36, 53, 69], bays: 4)
            context.middleEastBoxes(ink.pale, [[156, 7.4, 18, 7]])
            context.middleEastBoxes(ink.middleEastClay.shade, [[157, 8.8, 16, 5.6]])
            for left in [159.0, 164, 169] {
                context.fill(.middleEastArch([left, 9.6, 2.2, 4.4], rise: 1.1), with: .color(ink.deep))
            }
        }

        static let garden: NativeCountryDrawing = { context, ink in
            let sand = ink.middleEastSand, green = ink.middleEastGreen, clay = ink.middleEastClay
            for (spot, width, height) in [
                (SIMD2(120.0, 114.0), 20.0, 15.0), (SIMD2(206.0, 114.0), 24.0, 20.0), (SIMD2(218.0, 114.0), 20.0, 26.0),
            ] { context.middleEastClump(spot, width: width, height: height, green) }
            context.middleEastPaint([
                (clay.base, [(104, 124), (105, 111), (224, 111), (224, 124)]),
                (ink.pale, [(104.4, 110), (224, 110), (224, 112), (104.4, 112)]),
            ])
            for left in stride(from: 108.0, to: 220, by: 9) {
                context.fill(.middleEastArch([left, 114.6, 4.6, 7], rise: 2.3), with: .color(clay.dark))
                context.middleEastPaint([(ink.pale, [(left + 5, 110.4), (left + 6.4, 107.4), (left + 7.8, 110.4)])])
            }
            context.middleEastMold([
                (sand.shade, [(30, 138), (62, 125), (104, 121), (150, 122), (234, 120), (244, 138)]),
                (sand.base, [(6, 138), (40, 127.4), (86, 124), (130, 125), (180, 123.8), (244, 123), (244, 138)]),
                (sand.light, [(24, 134), (54, 127), (88, 125), (120, 126), (96, 128.4), (58, 130.6)]),
            ])
            for (place, size) in [(110.0, 1.0), (192.0, 1.2), (214.0, 1.0)] {
                let spot = context.middleEastPlaced(place, 130, scale: size)
                for lean in [-5.0, -2.4, 0.4, 3, 5.4] {
                    spot.middleEastPaint([
                        (
                            lean < 0 ? green.shade : green.light,
                            [(lean * 0.3 - 1.1, 0), (lean, -11 + abs(lean) * 0.8), (lean * 0.3 + 1.1, 0)]
                        )
                    ])
                }
            }
            context.ground(ink)
        }

        static func goats(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (start, scale, lag) in [(3.0, 0.74, 0.36), (34.0, 0.92, 0.0)] {
                var gait = NativeMiddleEastGait(reach: 3.8, lift: 2.6, distance: 34, scale: scale, travel: travel)
                gait.phase += lag
                NativeMiddleEastGoat.walk(
                    context.middleEastPlaced(start + 34 * travel, 129, scale: scale), ink, gait, pied: lag == 0)
            }
        }

        private static func pillar(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let clay = ink.middleEastClay
            let rock = Path.middleEastSmooth([
                (108, 128), (112, 108), (118, 98), (120, 88), (140, 82), (160, 80), (196, 82), (211, 86), (214, 100),
                (218, 112), (222, 128),
            ])
            context.middleEastInside(rock, clay.shade) { inner in
                inner.middleEastPaint([
                    (clay.base, [(104, 130), (116, 94), (124, 84), (134, 84), (130, 100), (136, 114), (128, 130)]),
                    (clay.dark, [(150, 80), (156, 94), (150, 108), (158, 130), (146, 130), (142, 108), (146, 94)]),
                    (clay.base, [(166, 80), (178, 80), (174, 94), (182, 110), (176, 130), (166, 130), (170, 108)]),
                    (clay.dark, [(196, 80), (214, 84), (224, 130), (200, 130), (204, 108), (194, 96)]),
                ])
            }
        }

        private static func storey(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: SIMD4<Double>, floors: [Double], bays: Int
        ) {
            let clay = ink.middleEastClay, left = frame.x, top = frame.y, width = frame.z, foot = top + frame.w
            context.middleEastBoxes(clay.base, [frame])
            context.middleEastBoxes(clay.shade, [[left + width * 0.8, top, width * 0.2, frame.w]])
            context.middleEastBoxes(ink.pale, [[left - 0.8, top - 1.6, width + 1.6, 2.4]])
            for place in [left - 0.8, left + width * 0.3, left + width * 0.62, left + width - 2.2] {
                context.middleEastPaint([
                    (
                        ink.pale,
                        [
                            (place, top - 1), (place + 0.4, top - 4), (place + 1.5, top - 6), (place + 2.6, top - 4),
                            (place + 3, top - 1),
                        ]
                    )
                ])
            }
            let step = (width - 3) / Double(bays)
            for floor in floors {
                for bay in 0..<bays { window(context, ink, [left + 1.5 + step * (Double(bay) + 0.5), floor]) }
                let line = floor + 14.2
                guard line < foot - 1 else { continue }
                let teeth = stride(from: left, through: left + width, by: 1.9).enumerated().map {
                    ($0.element, line + ($0.offset.isMultiple(of: 2) ? 0.9 : -0.9))
                }
                context.middleEastLine(ink.pale, 0.9, teeth)
            }
        }

        private static func window(_ context: GraphicsContext, _ ink: NativeCountryInk, _ spot: SIMD2<Double>) {
            context.fill(.middleEastArch([spot.x - 3.5, spot.y, 7, 5], rise: 3.4), with: .color(ink.pale))
            context.middleEastBoxes(ink.pale, [[spot.x - 3.1, spot.y + 5, 6.2, 7.4]])
            context.fill(.middleEastArch([spot.x - 2.3, spot.y + 1.2, 4.6, 3.2], rise: 2.2), with: .color(ink.accent))
            context.middleEastBoxes(ink.deep, [[spot.x - 2, spot.y + 6, 4, 5.4]])
            context.middleEastBoxes(ink.slope, [[spot.x - 0.4, spot.y + 6, 0.8, 5.4]])
        }
    }

    enum NativeMiddleEastGoat {
        static func walk(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ gait: NativeMiddleEastGait, pied: Bool
        ) {
            let clay = ink.middleEastClay, coat = pied ? ink.middleEastSand.light : clay.dark,
                patch = pied ? clay.dark : clay.shade,
                far = coat.mix(with: ink.deep, by: 0.3)
            for (hip, offset, hind) in [(7.4, 0.5, true), (19.6, 0.75, false)] {
                limb(context, ink, (hip, hind), gait.foot(offset), far)
            }
            context.middleEastMold([
                (patch, [(3.4, -19), (0.4, -23), (-1, -21.4), (1.4, -17)]),
                (
                    coat,
                    [
                        (2.4, -17), (5, -20.4), (12, -20.8), (18, -20), (22, -21.4), (25, -17), (23, -11.4), (16, -9),
                        (9, -9.6), (3.6, -11.4),
                    ]
                ),
                (patch, [(2.6, -16.8), (5, -20.2), (11, -20.6), (13, -16), (10, -12.6), (4, -12.4)]),
                (coat, [(18.4, -19.6), (22, -24.6), (25, -28), (28, -26), (27, -20), (24.6, -14)]),
                (far, [(8, -10.6), (15, -11), (21, -12), (16, -9), (9, -9.6)]),
            ])
            for (hip, offset, hind) in [(6.4, 0.0, true), (18.6, 0.25, false)] {
                limb(context, ink, (hip, hind), gait.foot(offset), hind ? patch : coat)
            }
            head(context.middleEastPlaced(25, -27 + sin(gait.phase * 4 * .pi) * 0.5), ink, coat, patch)
        }

        private static func limb(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ joint: (Double, Bool), _ step: SIMD2<Double>,
            _ color: Color
        ) {
            let (hip, hind) = joint
            context.middleEastLimb(
                NativeMiddleEastLimb(
                    hip: [hip, -12.6], upper: 6.2, lower: 7, width: hind ? [5, 2.2, 1.6] : [3.8, 2.1, 1.6], hind: hind),
                step, color, hoof: ink.deep)
        }

        private static func head(_ place: GraphicsContext, _ ink: NativeCountryInk, _ coat: Color, _ patch: Color) {
            place.middleEastMold([
                (ink.slope, [(1.6, -3), (0.4, -7), (-3, -9.4), (-6.6, -8.4), (-3, -7.6), (-1.4, -5), (-0.6, -2)]),
                (
                    coat,
                    [(-1.6, -1.4), (1.4, -3.8), (4.6, -2.6), (8.4, 1.6), (8.4, 3.8), (5.4, 4.2), (1.4, 4), (-1.6, 3)]
                ), (patch, [(4.4, -2.6), (8.4, 1.6), (8.4, 3.6), (6.4, 3), (4, 0)]),
                (patch, [(-0.6, -1.4), (-4.4, 0.6), (-5.4, 3.4), (-3, 2.6), (0.4, 0.8)]),
                (coat, [(3.4, 3.6), (4.4, 8), (5.8, 3.8)]),
            ])
            place.disc(CGPoint(x: 3.2, y: -0.6), 0.75, ink.deep)
        }
    }
#endif
