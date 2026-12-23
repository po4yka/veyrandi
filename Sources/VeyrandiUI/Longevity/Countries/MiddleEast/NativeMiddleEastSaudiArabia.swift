#if os(iOS)
    import SwiftUI

    enum NativeSaudiArabiaScene {
        static let mesas: NativeCountryDrawing = { context, ink in
            for (points, light, shade) in [
                (
                    [(62.0, 134.0), (72, 112), (78, 100), (86, 97), (96, 98), (102, 108), (112, 134)], ink.haze,
                    ink.stone
                ), ([(190.0, 134.0), (196, 86), (204, 76), (214, 73), (224, 76), (224, 134)], ink.haze, ink.stone),
            ] {
                context.middleEastInside(.polygon(points), light) { inner in
                    inner.middleEastPaint([
                        (
                            shade,
                            [
                                (points[3].0 + 3, 60), (points[3].0 + 5, 104), (points[3].0 + 1, 134), (240, 134),
                                (240, 60),
                            ].map { ($0.0, $0.1) }
                        )
                    ])
                    for level in [106.0, 113.0, 90.0] {
                        inner.middleEastBoxes(ink.slope, [[points[0].0, level, 60, 0.9]])
                    }
                }
            }
        }

        static let elephant: NativeCountryDrawing = { context, ink in
            let rock = tone(ink), body = shape.subtracting(gap)
            context.middleEastInside(body, rock.base) { inner in
                inner.middleEastMold([
                    (
                        rock.light,
                        [
                            (92, 60), (112, 38), (136, 26), (150, 24), (134, 40), (122, 54), (114, 72), (110, 96),
                            (104, 130), (90, 130),
                        ]
                    ),
                    (rock.shade, [(166, 18), (172, 44), (164, 70), (170, 96), (164, 130), (230, 130), (230, 20)]),
                    (rock.dark, [(200, 30), (196, 60), (202, 90), (198, 130), (230, 130), (230, 30)]),
                    (rock.shade, [(134, 62), (142, 74), (140, 96), (146, 130), (134, 130), (130, 96)]),
                ])
                for (index, level) in [40.0, 49, 57, 66, 76, 87, 97].enumerated() {
                    let sway = index.isMultiple(of: 2) ? 1.4 : -1.2
                    inner.middleEastLine(
                        index % 3 == 1 ? rock.dark : rock.shade, index % 3 == 1 ? 1.6 : 0.9,
                        [
                            (88, level + 2), (112, level + sway), (138, level - sway), (168, level + sway),
                            (194, level), (220, level - 1),
                        ])
                }
                inner.middleEastMold([
                    (rock.dark, [(124, 111), (142, 108), (166, 110), (192, 107), (220, 109), (222, 128), (124, 128)])
                ])
                inner.middleEastMold([(rock.dark, [(96, 112), (106, 109), (118, 112), (118, 128), (94, 128)])])
                pockets(inner, rock)
            }
            context.fill(gap.subtracting(gap.offsetBy(dx: -4.4, dy: 0)).intersection(shape), with: .color(rock.dark))
        }

        static let sand: NativeCountryDrawing = { context, ink in
            let sand = ink.middleEastSand, rock = tone(ink)
            context.middleEastMold([
                (sand.shade, [(38, 138), (68, 124), (100, 119), (140, 120), (180, 118.4), (234, 118), (244, 138)]),
                (sand.base, [(8, 138), (40, 127.4), (84, 123.4), (132, 124.6), (184, 123), (244, 123), (244, 138)]),
                (sand.light, [(28, 134), (56, 127), (90, 124.4), (124, 125.6), (100, 128), (60, 130.4)]),
            ])
            for (left, base, width, height) in [
                (84.0, 125.0, 15.0, 8.0), (76.0, 127.0, 9.0, 5.0), (204.0, 126.0, 18.0, 11.0),
                (150.0, 127.0, 10.0, 5.0),
            ] {
                context.middleEastMold([
                    (
                        rock.shade,
                        [
                            (left, base), (left + 1, base - height * 0.7), (left + width * 0.5, base - height),
                            (left + width * 0.94, base - height * 0.64), (left + width, base),
                        ]
                    )
                ])
                context.middleEastMold([
                    (
                        rock.light,
                        [
                            (left + 1, base - 1), (left + 1.6, base - height * 0.66),
                            (left + width * 0.46, base - height * 0.94), (left + width * 0.42, base - height * 0.4),
                        ]
                    )
                ])
            }
            for (place, size) in [(112.0, 10.0), (170.0, 11.0), (190.0, 9.0)] {
                context.middleEastClump([place, 130], width: size, height: size * 0.56, ink.middleEastGreen)
            }
            context.ground(ink)
        }

        static func balloon(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var place = context.middleEastPlaced(
                32 + 38 * NativeMiddleEastWing.glide(travel), 104 - 42 * travel, scale: 0.94)
            place.rotate(by: .degrees(sin(travel * .pi * 3 + 0.4) * 4))
            NativeMiddleEastBalloon.float(place, ink, flame: 0.6 + 0.4 * sin(travel * 34))
        }

        private static func tone(_ ink: NativeCountryInk) -> NativeMiddleEastTone {
            let sand = ink.middleEastSand, clay = ink.middleEastClay
            return NativeMiddleEastTone(
                light: sand.base.mix(with: ink.accent, by: 0.16), base: sand.base.mix(with: ink.roof, by: 0.5),
                shade: clay.shade.mix(with: ink.accent, by: 0.2), dark: clay.dark)
        }

        private static var shape: Path {
            .middleEastSmooth([
                (95, 126), (97, 112), (94, 98), (95, 82), (92, 68), (97, 54), (106, 43), (119, 33), (134, 25),
                (150, 19), (166, 17), (182, 20), (196, 26), (206, 38), (211, 54), (209, 70), (213, 88), (208, 104),
                (212, 126), (170, 129), (130, 129),
            ])
        }

        private static var gap: Path {
            .middleEastSmooth([
                (114, 136), (113, 118), (110, 100), (111, 82), (116, 70), (122, 65), (127, 71), (128, 86), (125, 102),
                (128, 118), (130, 136),
            ])
        }

        private static func pockets(_ inner: GraphicsContext, _ rock: NativeMiddleEastTone) {
            for (left, top, width) in [
                (146.0, 60.0, 7.0), (158.0, 71.0, 9.0), (178.0, 53.0, 8.0), (186.0, 80.0, 9.0), (150.0, 90.0, 7.0),
                (174.0, 93.0, 8.0), (100.0, 70.0, 5.0), (142.0, 42.0, 7.0), (168.0, 34.0, 8.0),
            ] {
                inner.middleEastMold([
                    (
                        rock.dark,
                        [
                            (left, top), (left + width * 0.4, top - 1.6), (left + width, top - 0.4),
                            (left + width * 0.7, top + 1.6), (left + 1, top + 1.4),
                        ]
                    )
                ])
            }
        }
    }

    enum NativeMiddleEastBalloon {
        static func float(_ place: GraphicsContext, _ ink: NativeCountryInk, flame: Double) {
            let envelope = Path { path in
                path.move(to: CGPoint(x: -4, y: 12))
                path.addCurve(
                    to: CGPoint(x: -17, y: -13), control1: CGPoint(x: -8, y: 4), control2: CGPoint(x: -17, y: -2))
                path.addCurve(
                    to: CGPoint(x: 17, y: -13), control1: CGPoint(x: -17, y: -36), control2: CGPoint(x: 17, y: -36))
                path.addCurve(to: CGPoint(x: 4, y: 12), control1: CGPoint(x: 17, y: -2), control2: CGPoint(x: 8, y: 4))
                path.closeSubpath()
            }
            for left in [-3.4, -1.2, 1.2, 3.4] { place.middleEastLine(ink.ridge, 0.7, [(left * 1.1, 11), (left, 20)]) }
            place.middleEastInside(envelope, ink.accent) { inner in
                for (half, color) in [(12.6, ink.pale), (8.0, ink.roof), (3.4, ink.accent)] {
                    inner.fill(gore(half), with: .color(color))
                }
                inner.middleEastMold([
                    (ink.middleEastClay.shade, [(9, -34), (14, -14), (4.6, 12), (20, 12), (20, -34)])
                ])
                inner.middleEastMold([(ink.mid, [(-20, -9), (0, -5.6), (20, -9), (20, -5), (0, -1.6), (-20, -5)])])
                inner.middleEastLine(ink.pale, 0.9, [(-20, -10.4), (0, -7), (20, -10.4)])
            }
            place.middleEastBoxes(ink.ridge, [[-4.4, 11.4, 8.8, 1.4]])
            place.middleEastMold([(ink.accent, [(-1.3, 18), (-1, 15.6), (0, 17 - 3.6 * flame), (1, 15.6), (1.3, 18)])])
            place.middleEastPaint([
                (ink.middleEastClay.shade, [(-4, 20), (4, 20), (3.4, 26), (-3.4, 26)]),
                (ink.middleEastClay.dark, [(1.4, 20), (4, 20), (3.4, 26), (1.4, 26)]),
                (ink.middleEastSand.base, [(-4.6, 19), (4.6, 19), (4.6, 20.6), (-4.6, 20.6)]),
            ])
            place.middleEastBoxes(ink.middleEastClay.dark, [[-3.6, 22.4, 5, 0.8]])
        }

        private static func gore(_ half: Double) -> Path {
            Path { path in
                path.move(to: CGPoint(x: -half * 0.24, y: 12))
                path.addCurve(
                    to: CGPoint(x: 0, y: -31), control1: CGPoint(x: -half * 1.3, y: -2),
                    control2: CGPoint(x: -half * 1.3, y: -28))
                path.addCurve(
                    to: CGPoint(x: half * 0.24, y: 12), control1: CGPoint(x: half * 1.3, y: -28),
                    control2: CGPoint(x: half * 1.3, y: -2))
                path.closeSubpath()
            }
        }
    }
#endif
