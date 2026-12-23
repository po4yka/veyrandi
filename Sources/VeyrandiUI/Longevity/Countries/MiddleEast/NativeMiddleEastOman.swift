#if os(iOS)
    import SwiftUI

    enum NativeOmanScene {
        static let mountains: NativeCountryDrawing = { context, ink in
            let far = Path.polygon([
                (52, 134), (66, 112), (78, 104), (86, 92), (96, 88), (104, 76), (112, 80), (120, 62), (130, 56),
                (138, 64), (146, 50), (156, 44), (166, 54), (174, 40), (184, 34), (194, 44), (204, 38),
                (224, 52), (224, 134),
            ])
            context.middleEastInside(far, ink.stone) { inner in
                inner.middleEastPaint([
                    (
                        ink.slope,
                        [(130, 56), (138, 64), (134, 84), (142, 100), (138, 134), (116, 134), (126, 96), (124, 74)]
                    ), (ink.slope, [(104, 76), (112, 80), (108, 96), (112, 134), (92, 134), (102, 100)]),
                    (
                        ink.slope,
                        [(156, 44), (166, 54), (164, 74), (174, 96), (170, 134), (150, 134), (158, 92), (152, 66)]
                    ),
                    (
                        ink.slope,
                        [(184, 34), (194, 44), (190, 66), (200, 84), (196, 134), (178, 134), (188, 90), (180, 60)]
                    ),
                    (ink.slope, [(204, 38), (224, 52), (224, 134), (208, 134), (212, 80)]),
                    (ink.haze, [(86, 92), (96, 88), (92, 104), (80, 112)]),
                    (ink.haze, [(120, 62), (130, 56), (124, 74), (114, 84)]),
                    (ink.haze, [(146, 50), (156, 44), (152, 60), (142, 72)]),
                    (ink.haze, [(174, 40), (184, 34), (180, 54), (170, 64)]),
                ])
            }
        }

        static let fort: NativeCountryDrawing = { context, ink in
            crag(context, ink)
            stronghold(context, ink)
            houses(context, ink)
        }

        static let harbour: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([
                (ink.haze, [(100, 116), (224, 116), (224, 118.4), (100, 118.4)]),
                (ink.slope, [(98, 118), (224, 118), (224, 124), (100, 124)]),
            ])
            for left in stride(from: 104.0, to: 222, by: 9) { context.middleEastBoxes(ink.mid, [[left, 119, 1, 5]]) }
            for (index, left) in [106.0, 150, 205].enumerated() {
                context.middleEastDatePalm(
                    [left + 4, 117], height: index.isMultiple(of: 2) ? 16 : 13,
                    lean: index.isMultiple(of: 2) ? 1.6 : -1.6, ink)
            }
            context.middleEastSea(top: 121, from: 8, ink)
            context.middleEastSwell(
                ink.slope, [[42, 125.4, 18], [84, 124.4, 20], [128, 127, 20], [172, 125.4, 20], [198, 128, 16]])
            context.middleEastSwell(
                ink.pale, [[62, 128.4, 10], [106, 128.8, 11], [150, 125, 10], [188, 128.6, 10]], height: 1.1)
            for (left, width) in [(96.0, 11.0), (106.0, 8.0), (90.0, 7.0)] {
                context.middleEastPaint([
                    (
                        ink.ridge,
                        [
                            (left, 125), (left + 1, 120), (left + width * 0.5, 117.6), (left + width, 121),
                            (left + width + 1, 125),
                        ]
                    ),
                    (
                        ink.slope,
                        [
                            (left + 1, 120), (left + width * 0.5, 117.6), (left + width * 0.6, 120),
                            (left + width * 0.3, 122.4),
                        ]
                    ),
                ])
            }
            context.ground(ink)
        }

        static func dolphins(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var air = context
            air.clip(to: Path(CGRect(x: -20, y: -20, width: 260, height: 145)))
            for (index, start) in [SIMD2(0.0, 0.34), SIMD2(27.0, 0.0)].enumerated() {
                let phase = (travel * 2.5 + start.y) * .pi, rise = abs(sin(phase)), size = index == 0 ? 0.66 : 0.8
                let left = start.x + 28 * travel, slope = cos(phase) * (sin(phase) < 0 ? -1 : 1)
                var place = air.middleEastPlaced(left + 20 * size, 130 - 24 * rise * size, scale: size)
                place.rotate(by: .degrees(-34 * slope))
                NativeMiddleEastDolphin.leap(place, ink, bend: sin(phase * 2 + 0.6))
                for (edge, push) in [(4.0, -1.0), (36.0, 1.0)] where left + edge * size > 27 {
                    let foam = context.middleEastPlaced(left + edge * size, 125.6, scale: size * (1.24 - rise * 0.6))
                    foam.middleEastMold([
                        (
                            ink.pale,
                            [
                                (-7, 1), (-4 + push, -2.4), (-1.6, -0.6), (0.6 + push * 2, -4.6), (2.4, -0.8),
                                (5.6 + push, -2.4), (8, 1), (0, 2),
                            ]
                        )
                    ])
                }
            }
        }

        private static func crag(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let clay = ink.middleEastClay
            let rock = Path.polygon([
                (96, 122), (104, 108), (112, 104), (118, 92), (126, 86), (132, 74), (142, 68), (152, 60), (164, 57),
                (180, 58), (192, 62), (202, 74), (212, 80), (224, 92), (224, 122),
            ])
            context.middleEastInside(rock, clay.shade) { inner in
                inner.middleEastPaint([
                    (clay.base, [(104, 108), (112, 104), (118, 92), (126, 86), (122, 100), (112, 122), (96, 122)]),
                    (clay.base, [(132, 74), (142, 68), (152, 60), (148, 78), (136, 90), (130, 104), (126, 90)]),
                    (
                        clay.dark,
                        [(152, 60), (164, 57), (160, 74), (166, 92), (156, 122), (142, 122), (152, 92), (148, 78)]
                    ), (clay.base, [(172, 58), (182, 58), (178, 76), (184, 96), (174, 100), (168, 80)]),
                    (
                        clay.dark,
                        [(192, 62), (202, 74), (212, 80), (224, 92), (224, 122), (196, 122), (202, 96), (190, 78)]
                    ),
                ])
            }
        }

        private static func stronghold(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let sand = ink.middleEastSand
            context.middleEastPaint([
                (sand.base, [(126, 78), (138, 71), (152, 62), (152, 73), (138, 82), (126, 90)]),
                (sand.base, [(152, 52), (190, 52), (194, 68), (150, 68)]),
                (sand.shade, [(176, 52), (190, 52), (194, 68), (177, 68)]),
                (sand.shade, [(190, 58), (204, 70), (214, 77), (214, 87), (204, 81), (192, 70)]),
            ])
            for (left, top) in [
                (127.0, 75.4), (131.4, 72.8), (135.8, 70.4), (140.2, 67.6), (144.6, 64.8), (148.6, 62.2),
            ] { merlon(context, sand.light, left, top) }
            for left in stride(from: 153.4, to: 189, by: 4.4) {
                merlon(context, left < 176 ? sand.light : sand.shade, left, 49.4)
            }
            for (left, top) in [(193.4, 59.4), (198.0, 63.4), (202.6, 67.2), (207.2, 70.6)] {
                merlon(context, sand.shade, left, top)
            }
            for left in [156.0, 163, 170] { context.middleEastBoxes(sand.dark, [[left, 57, 1.6, 3.6]]) }
            for left in [180.0, 186] { context.middleEastBoxes(ink.ridge, [[left, 57, 1.6, 3.6]]) }
            for (center, top, width, height) in [
                (128.0, 68.0, 13.0, 23.0), (208.0, 68.0, 13.0, 20.0), (171.0, 24.0, 21.0, 33.0),
            ] {
                context.middleEastRound([center, top, width, height], flare: 1.2, sand)
                context.middleEastRing([center, top, width, 3.6], count: width > 15 ? 7 : 5, sand)
                context.middleEastBoxes(sand.dark, [[center - width * 0.46, top + 4.4, width * 0.92, 0.9]])
                for along in [-0.26, 0.04, 0.3] {
                    context.middleEastBoxes(ink.ridge, [[center + width * along, top + height * 0.38, 1.6, 3.4]])
                }
            }
            context.middleEastBoxes(ink.ridge, [[166.4, 43, 1.8, 3.6], [173.4, 43, 1.8, 3.6]])
        }

        private static func merlon(_ context: GraphicsContext, _ color: Color, _ left: Double, _ top: Double) {
            context.fill(.middleEastArch([left, top, 2.8, 5], rise: 1.4), with: .color(color))
        }

        private static func houses(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            for (left, top, width) in [
                (104.0, 103.0, 18.0), (121.0, 97.0, 20.0), (140.0, 101.0, 22.0), (161.0, 95.0, 21.0),
                (181.0, 100.0, 20.0), (200.0, 94.0, 24.0),
            ] {
                context.middleEastBoxes(ink.pale, [[left, top, width, 117 - top]])
                context.middleEastBoxes(ink.stone, [[left + width * 0.78, top, width * 0.22, 117 - top]])
                context.middleEastBoxes(ink.haze, [[left - 0.5, top - 1, width + 1, 1.8]])
                for place in stride(from: left + 1, to: left + width - 1.6, by: 2.8) {
                    context.middleEastBoxes(ink.pale, [[place, top - 2.6, 1.3, 2]])
                }
                context.middleEastArches(
                    ink.slope, [left + 1.6, 110.6, width - 3, 6.4], count: Int(width / 4.6), rise: 1.8)
                let span = width - 5
                for step in 0..<3 {
                    let place = left + 2.4 + span * Double(step) / 3
                    context.fill(.middleEastArch([place, top + 3.4, 2.4, 5], rise: 1.2), with: .color(ink.mid))
                }
                context.middleEastBoxes(ink.middleEastClay.shade, [[left + 1.6, top + 8.6, span * 0.86, 1]])
            }
        }
    }

    enum NativeMiddleEastDolphin {
        static func leap(_ place: GraphicsContext, _ ink: NativeCountryInk, bend: Double) {
            let back = ink.ridge, tail = bend * 2.4
            place.middleEastMold([
                (
                    back,
                    [
                        (-18, 1 + tail * 0.6), (-24, -4 + tail), (-28.6, -5 + tail), (-26, 0.4 + tail),
                        (-29, 5.6 + tail), (-23.4, 5 + tail), (-17, 2.6 + tail * 0.5),
                    ]
                ),
                (
                    back,
                    [
                        (-20, 1.6 + tail * 0.6), (-12, -2.6), (-2, -6.2), (8, -6), (15, -3.6), (17.6, -1.2), (24, 0.4),
                        (24, 2.2), (17, 3), (8, 5.4), (-2, 5), (-12, 3.4),
                    ]
                ),
                (ink.slope, [(-15, 1.4), (-6, 0), (4, -0.6), (12, -0.4), (16.6, 0.8), (12, 3), (2, 4), (-8, 3.4)]),
                (ink.pale, [(-8, 3.4), (2, 2.6), (12, 1.8), (18, 1.2), (24, 1.8), (17, 3), (8, 5.4), (-1, 5)]),
                (back, [(-5, -5), (-6.4, -9), (-10, -12), (-3.6, -10.6), (2.4, -5.8)]),
                (back, [(4.4, 2.4), (1.6, 7), (-3, 10.6), (0, 4.6), (1, 1.8)]),
            ])
            place.disc(CGPoint(x: 13.4, y: -0.8), 0.9, ink.deep)
            place.middleEastLine(ink.deep, 0.7, [(17, 1), (21, 1.4), (23.6, 1.4)])
        }
    }
#endif
