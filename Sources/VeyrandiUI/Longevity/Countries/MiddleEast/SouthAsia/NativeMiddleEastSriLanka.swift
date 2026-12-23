#if os(iOS)
    import SwiftUI

    enum NativeSriLankaScene {
        static let jungle: NativeCountryDrawing = { context, ink in
            context.middleEastMold([
                (ink.haze, [(44, 138), (70, 108), (100, 92), (130, 88), (168, 92), (206, 78), (236, 84), (244, 138)]),
                (ink.stone, [(60, 138), (86, 114), (112, 103), (150, 104), (190, 96), (236, 92), (244, 138)]),
            ])
        }

        static let rock: NativeCountryDrawing = { context, ink in
            let clay = ink.middleEastClay, green = ink.middleEastGreen
            context.middleEastMold([
                (
                    green.dark,
                    [(72, 138), (90, 112), (112, 98), (136, 84), (168, 78), (200, 86), (232, 100), (240, 138)]
                )
            ])
            let rock = Path.middleEastSmooth([
                (118, 108), (120, 94), (117, 80), (118, 66), (114, 52), (115, 38), (120, 29), (132, 26.6), (150, 25),
                (168, 24.6),
                (188, 26), (201, 29), (207, 39), (206, 54), (209, 68), (205, 82), (208, 96), (212, 110), (164, 114),
            ])
            context.middleEastInside(rock, clay.base) { inner in
                strata(inner, clay)
            }
            summit(context, ink)
            stairs(context, ink)
        }

        static let trees: NativeCountryDrawing = { context, ink in
            let green = ink.middleEastGreen
            context.middleEastClump([196, 124], width: 34, height: 24, green)
            context.middleEastClump([118, 125], width: 24, height: 17, green)
            terrace(context, ink)
            context.middleEastMold([
                (green.base, [(18, 138), (40, 126), (76, 122.6), (120, 123.4), (170, 122), (236, 123), (240, 138)]),
                (green.light, [(30, 134), (52, 126), (84, 123.4), (112, 125), (84, 127), (54, 130)]),
            ])
            context.middleEastCoconutPalm([211, 131], height: 58, lean: -5, ink)
            context.middleEastCoconutPalm([200, 131], height: 40, lean: 5, ink)
            for (left, size) in [(186.0, 1.0), (213.0, 1.2), (124.0, 0.8)] {
                leaves(context.middleEastPlaced(left, 130, scale: size), green)
            }
            context.ground(ink)
        }

        static func elephant(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let place = context.middleEastPlaced(18 + 38 * travel, 127, scale: 0.9)
            NativeMiddleEastElephant.draw(
                place, ink,
                NativeMiddleEastGait(reach: 4, lift: 1.8, stance: 0.68, distance: 38, scale: 0.9, travel: travel))
        }

        private static func strata(_ inner: GraphicsContext, _ clay: NativeMiddleEastTone) {
            inner.middleEastMold([
                (
                    clay.light,
                    [(106, 20), (132, 24), (125, 40), (129, 56), (126, 72), (132, 90), (128, 112), (104, 112)]
                ),
                (clay.shade, [(182, 20), (180, 42), (186, 60), (181, 82), (186, 112), (222, 110), (222, 20)]),
                (clay.dark, [(198, 20), (195, 42), (200, 60), (195, 82), (200, 114), (222, 112), (222, 20)]),
            ])
            for (left, top, depth, width) in [
                (139.0, 24.0, 44.0, 2.4), (147.0, 22.0, 30.0, 1.8), (153.0, 22.0, 56.0, 3.0), (161.0, 22.0, 24.0, 1.8),
                (168.0, 22.0, 46.0, 2.6), (175.0, 22.0, 34.0, 1.8),
            ] {
                inner.middleEastMold([
                    (
                        clay.shade,
                        [
                            (left - width, top), (left + width, top), (left + width * 0.9, top + depth * 0.5),
                            (left + width * 0.2, top + depth), (left - width * 0.6, top + depth * 0.6),
                        ]
                    )
                ])
            }
            inner.middleEastLine(clay.shade, 1, [(118, 47), (127, 49), (136, 47)])
            inner.middleEastLine(clay.shade, 1, [(118, 66), (126, 69), (133, 67)])

        }

        private static func summit(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let green = ink.middleEastGreen, clay = ink.middleEastClay
            for (left, top, width) in [(138.0, 20.0, 30.0), (147.0, 15.6, 17.0), (172.0, 21.6, 16.0)] {
                context.middleEastBoxes(clay.shade, [[left, top, width, 8]])
                context.middleEastBoxes(clay.light, [[left, top, width, 1.6]])
            }
            context.middleEastBoxes(clay.dark, [[150, 19, 2, 1.4], [155, 19, 2, 1.4], [160, 19, 2, 1.4]])
            for (center, base, size) in [
                (128.0, 30.0, 13.0), (139.0, 26.4, 8.0), (169.0, 26.0, 9.0), (191.0, 29.6, 14.0),
            ] {
                context.middleEastClump([center, base], width: size, height: size * 0.72, green)
            }
        }

        private static func stairs(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let clay = ink.middleEastClay, steel = StrokeStyle(lineWidth: 1.2, lineCap: .round, lineJoin: .round)
            let climb: [(Double, Double)] = [
                (158, 92), (168, 86), (158, 80), (168, 74), (158, 68), (168, 62), (186, 58), (199, 50), (201, 36),
            ]
            var path = Path()
            path.move(to: CGPoint(x: climb[0].0, y: climb[0].1))
            for spot in climb.dropFirst() { path.addLine(to: CGPoint(x: spot.0, y: spot.1)) }
            context.stroke(path, with: .color(clay.light), style: steel)
            context.middleEastPaint([
                (clay.light, [(117.4, 77), (158, 74.6), (158, 77.6), (117, 80)]),
                (clay.dark, [(117, 80), (158, 77.6), (158, 78.8), (117, 81.4)]),
            ])
        }

        private static func terrace(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let brick = ink.middleEastClay
            context.middleEastPaint([
                (brick.shade, [(131, 126), (133, 103), (191, 103), (194, 126)]),
                (brick.base, [(133, 103), (136, 99), (188, 99), (191, 103)]),
                (ink.stone, [(154, 126), (156.4, 91), (167.6, 91), (170, 126)]),
            ])
            for row in 0..<7 {
                let level = 94 + Double(row) * 4.6, half = 5.6 + Double(row) * 0.33
                context.middleEastBoxes(ink.ridge, [[162 - half, level, half * 2, 1.2]])
            }
            for row in 0..<3 {
                let level = 108 + Double(row) * 5
                context.middleEastBoxes(brick.dark, [[134, level, 5, 0.9], [186, level + 1.6, 5, 0.9]])
            }
            paw(context.middleEastPlaced(143.4, 126), ink)
            paw(context.middleEastPlaced(180.6, 126), ink)
        }

        private static func paw(_ context: GraphicsContext, _ ink: NativeCountryInk) {

            let tone = ink.middleEastSand, clay = ink.middleEastClay
            context.middleEastPaint([
                (clay.shade, [(-11.2, 0), (-10.4, -17), (-7, -21.8), (7.6, -21.8), (10.6, -17), (11.2, 0)]),
                (tone.light, [(-10.4, -8), (-9.4, -17), (-6.6, -20.6), (7, -20.6), (9.8, -17), (10.4, -8)]),
                (tone.shade, [(4, -20.6), (7, -20.6), (9.8, -17), (10.4, -8), (5.6, -8)]),
            ])
            for toe in [-7.2, 0.0, 7.2] {
                context.middleEastMold([
                    (
                        tone.dark,
                        [
                            (toe - 4, -3), (toe - 4.2, -11), (toe - 2, -14.6), (toe + 2, -14.6), (toe + 4.2, -11),
                            (toe + 4, -3),
                        ]
                    ),
                    (
                        tone.base,
                        [
                            (toe - 3.4, -3.2), (toe - 3.5, -10.6), (toe - 1.6, -13.8), (toe + 1.6, -13.8),
                            (toe + 3, -10.6), (toe + 2.6, -3.2),
                        ]
                    ),
                    (
                        tone.light,
                        [(toe - 2.8, -8), (toe - 2.4, -11.6), (toe - 0.6, -13), (toe + 0.8, -11.6), (toe - 1, -9.4)]
                    ),
                ])
                context.middleEastMold([
                    (
                        ink.pale,
                        [
                            (toe - 2.6, -5.4), (toe, -7), (toe + 2.6, -5.4), (toe + 1.8, -1.4), (toe + 0.2, 1.4),
                            (toe - 1.6, -1.6),
                        ]
                    )
                ])
                context.middleEastMold([
                    (
                        ink.slope,
                        [(toe + 0.8, -6), (toe + 2.6, -5.4), (toe + 1.8, -1.4), (toe + 0.2, 1.4), (toe + 0.6, -2)]
                    )
                ])
            }
        }
        private static func leaves(_ context: GraphicsContext, _ tone: NativeMiddleEastTone) {
            context.middleEastMold([
                (tone.shade, [(0, 1), (-7, -3), (-11, -9), (-5, -7)]),
                (tone.shade, [(0, 1), (7, -3), (11, -9), (5, -7)]),
                (tone.light, [(0, 1), (-4, -7), (-4, -14), (0, -7)]),
                (tone.dark, [(0, 1), (3, -6), (6, -13), (0, -6)]),
            ])
        }
    }
#endif
