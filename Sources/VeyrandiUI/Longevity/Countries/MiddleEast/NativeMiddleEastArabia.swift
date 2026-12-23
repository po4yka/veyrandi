#if os(iOS)
    import SwiftUI

    enum NativeOmanScene {
        static let mountains: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([
                (
                    ink.slope,
                    [
                        (40, 132), (62, 100), (76, 78), (86, 84), (108, 50), (118, 58), (136, 26), (148, 40), (164, 18),
                        (180, 44), (196, 34), (220, 58), (220, 132),
                    ]
                ),
                (ink.mid, [(136, 26), (148, 40), (142, 60), (150, 82), (138, 110), (126, 84), (131, 56)]),
                (ink.mid, [(164, 18), (180, 44), (196, 34), (220, 58), (220, 100), (176, 100), (166, 72), (172, 48)]),
                (ink.mid, [(108, 50), (118, 58), (112, 76), (120, 100), (100, 110), (104, 76)]),
                (ink.mid, [(76, 78), (86, 84), (82, 100), (90, 120), (70, 120), (73, 96)]),
            ])
        }

        static let fort: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([
                (
                    ink.ridge,
                    [
                        (112, 122), (118, 100), (128, 88), (134, 76), (150, 70), (178, 72), (206, 66), (220, 72),
                        (220, 122),
                    ]
                ),
                (ink.deep, [(150, 70), (178, 72), (170, 88), (178, 122), (150, 122), (156, 96)]),
                (ink.deep, [(206, 66), (220, 72), (220, 122), (204, 122), (210, 90)]),
            ])
            context.middleEastBoxes(ink.pale, [[140, 58, 50, 16]])
            context.middleEastBoxes(ink.stone, [[176, 54, 20, 20]])
            context.middleEastMerlons(ink.pale, from: 146, to: 176, top: 58)
            keep(context, ink, [130, 48, 18, 30])
            keep(context, ink, [186, 32, 26, 38])
            context.middleEastBoxes(ink.ridge, [[156, 64, 1.8, 4.6], [164, 64, 1.8, 4.6], [172, 64, 1.8, 4.6]])
            for (left, top, width) in [(62.0, 98.0, 18.0), (80, 92, 22), (102, 97, 20)] {
                let body = CGRect(x: left, y: top, width: width, height: 118 - top)
                context.wall(body, ink)
                context.middleEastArches(ink.ridge, [left + 1, 108, width - 2, 10], count: Int(width / 6))
                context.windows(
                    CGRect(x: left + 1, y: top + 3, width: width - 2, height: 6), columns: Int(width / 5), rows: 1,
                    ink.deep)
                context.middleEastBoxes(ink.accent, [[left + 1, top + 9.4, width - 2, 1.2]])
                context.middleEastMerlons(ink.pale, from: left, to: left + width, top: top, step: 3.4)
            }
        }

        static let harbour: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([(ink.stone, [(46, 120), (52, 115), (220, 115), (220, 120)])])
            context.water(top: 118, from: 30, ink)
            context.ground(ink)
        }

        static func dhow(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeMiddleEastBoats.dhow(context.middleEastPlaced(34 + 88 * travel, 127), ink)
        }

        private static func keep(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: SIMD4<Double>) {
            let left = frame.x, top = frame.y, width = frame.z
            for (start, share, color) in [(0.0, 0.5, ink.pale), (0.5, 0.3, ink.stone), (0.8, 0.2, ink.slope)] {
                context.middleEastBoxes(color, [[left + width * start, top, width * share, frame.w]])
            }
            context.middleEastBoxes(ink.pale, [[left - 1, top, width * 0.8 + 1, 3]])
            context.middleEastBoxes(ink.stone, [[left + width * 0.8, top, width * 0.2 + 1, 3]])
            context.middleEastMerlons(ink.pale, from: left - 1, to: left + width + 1, top: top, step: 4.6)
            context.middleEastBoxes(
                ink.ridge,
                [
                    [left - 0.4, top + 3, width + 0.8, 1], [left + width * 0.2, top + 9, 1.9, 5],
                    [left + width * 0.56, top + 9, 1.9, 5],
                ])
        }
    }

    enum NativeSaudiArabiaScene {
        static let mesas: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([
                (
                    ink.haze,
                    [
                        (34, 132), (56, 104), (66, 102), (68, 90), (90, 88), (94, 100), (150, 98), (170, 70), (220, 66),
                        (220, 132),
                    ]
                ),
                (
                    ink.stone,
                    [(26, 132), (48, 116), (72, 112), (76, 104), (92, 103), (96, 112), (220, 108), (220, 132)]
                ),
            ])
        }

        static let elephant: NativeCountryDrawing = { context, ink in
            let light = ink.roof.mix(with: ink.pale, by: 0.35), shade = ink.roof.mix(with: ink.deep, by: 0.3)
            context.middleEastMold([
                (
                    ink.roof,
                    [
                        (102, 124), (104, 104), (105, 84), (110, 62), (120, 44), (138, 33), (158, 32), (178, 27),
                        (198, 32), (212, 48), (219, 74), (224, 124), (190, 128), (158, 124), (154, 104), (150, 86),
                        (141, 76), (131, 78), (124, 90), (121, 106), (122, 124), (112, 127),
                    ]
                ),
                (light, [(104, 116), (105, 86), (111, 62), (121, 45), (134, 37), (128, 56), (116, 76), (112, 100)]),
                (light, [(142, 34), (160, 33), (178, 28.6), (194, 33), (182, 40), (162, 42), (148, 44)]),
                (
                    shade,
                    [
                        (158, 124), (154, 104), (150, 86), (141, 76), (133, 77), (144, 70), (156, 80), (164, 102),
                        (170, 124),
                    ]
                ),
                (shade, [(198, 34), (212, 48), (219, 74), (224, 124), (204, 124), (206, 92), (200, 64)]),
                (shade, [(158, 52), (172, 50), (180, 60), (176, 76), (168, 70), (164, 60)]),
            ])
            for (width, points) in [
                (1.4, [(118.0, 62.0), (134, 58), (150, 60)]), (1.3, [(178, 48), (190, 50), (204, 60)]),
                (1.3, [(170, 88), (184, 86), (202, 90)]), (1.3, [(174, 106), (188, 103), (204, 107)]),
            ] as [(Double, [(Double, Double)])] {
                context.middleEastLine(shade, width, points)
            }
            context.fill(Path(ellipseIn: CGRect(x: 127, y: 48, width: 6, height: 4)), with: .color(shade))
        }

        static let sand: NativeCountryDrawing = { context, ink in
            context.middleEastMold([
                (ink.slope, [(24, 136), (60, 122), (104, 117), (140, 121), (180, 116), (230, 119), (240, 136)]),
                (ink.mid, [(116, 136), (150, 126), (190, 121), (230, 124), (240, 136)]),
            ])
            context.palm(78, base: 130, height: 32, lean: -4, ink)
            context.palm(88, base: 130, height: 23, lean: 4, ink)
            for (center, width) in [(98.0, 9.0), (186.0, 12.0), (204.0, 9.0)] {
                context.middleEastShrub(center, base: 130, width: width, ink.leaf)
            }
            context.ground(ink)
        }

        static func balloon(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeCountryTraffic.balloon(
                &context, ink, CGPoint(x: 58 + 30 * travel + 5 * sin(travel * 5), y: 82 - 52 * travel))
        }
    }
#endif
