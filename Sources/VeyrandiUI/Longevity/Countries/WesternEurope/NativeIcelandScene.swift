#if os(iOS)
    import SwiftUI

    enum NativeIcelandScene {
        static let peak: [(Double, Double)] = [
            (52, 111), (76, 106), (92, 101), (104, 94), (114, 85), (121, 73), (126, 60), (131, 46), (137, 32),
            (144, 21),
            (150, 16), (156, 19), (162, 30), (168, 45), (174, 60), (182, 74), (192, 86), (205, 95), (220, 100),
            (220, 112),
            (52, 112),
        ]

        static let mountain: NativeCountryDrawing = { context, ink in
            context.cloud(82, 36, width: 26, ink)
            context.westernEuropeShape(ink.slope, [(58, 106), (68, 100), (78, 98), (90, 101), (98, 106)])
            context.water(top: 104, from: 20, ink)
            context.westernEuropeShape(ink.slope, peak)
            var rock = context
            rock.clip(to: .polygon(peak))
            rock.westernEuropeShape(
                ink.mid,
                [
                    (150, 14), (152, 30), (149, 44), (155, 58), (152, 74), (158, 90), (156, 112), (220, 112), (220, 90),
                    (170, 14),
                ])
            strata(rock, ink)
            skirts(rock, ink)
        }

        static func strata(_ rock: GraphicsContext, _ ink: NativeCountryInk) {
            for (top, depth, start) in [
                (26.0, 1.2, 118.0), (31.0, 1.6, 146.0), (36.0, 1.2, 118.0), (42.0, 1.8, 134.0), (48.0, 1.2, 118.0),
                (54.0, 2.0, 122.0), (60.0, 1.2, 140.0), (66.0, 1.8, 118.0),
            ] {
                let end = start < 130 ? 160.0 : 188.0
                rock.westernEuropeShape(
                    ink.mid.mix(with: ink.deep, by: 0.3),
                    [
                        (start, top + 3), (149, top), (end, top + 1.4), (end, top + 1.4 + depth), (149, top + depth),
                        (start, top + 3 + depth),
                    ])
            }
            rock.westernEuropeShapes([
                (ink.pale, [(143.6, 23), (150, 16), (153, 18), (150, 23), (146, 25.4)]),
                (ink.pale, [(139, 34), (146, 32), (148.6, 33.4), (143, 36)]),
                (ink.pale, [(153, 33), (159, 34.6), (161, 37), (155, 35.8)]),
                (ink.pale, [(134, 48), (141, 45), (144, 46.4), (137, 50)]),
            ])
        }

        static func skirts(_ rock: GraphicsContext, _ ink: NativeCountryInk) {
            rock.westernEuropeShapes([
                (
                    ink.westernEuropeMeadow,
                    [
                        (60, 112), (90, 100), (112, 86), (124, 68), (128, 56), (131, 66), (134, 62), (136, 74),
                        (140, 68),
                        (143, 80), (147, 74), (152, 86), (156, 112),
                    ]
                ),
                (
                    ink.leaf,
                    [
                        (156, 112), (152, 86), (157, 76), (161, 84), (165, 66), (169, 72), (172, 62), (180, 74),
                        (190, 86),
                        (206, 95), (220, 99), (220, 112),
                    ]
                ),
                (
                    ink.leaf,
                    [(84, 112), (104, 100), (122, 88), (128, 78), (127, 92), (136, 86), (134, 100), (142, 112)]
                ),
                (ink.westernEuropeForest, [(172, 112), (178, 96), (188, 92), (202, 100), (220, 104), (220, 112)]),
            ])
        }

        static let falls: NativeCountryDrawing = { context, ink in
            ledge(context, ink)
            bridge(context, ink)
            cascades(context, ink)
        }

        static func bridge(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeShapes([
                (ink.slope, [(176, 93), (182, 93), (187, 99), (181, 104), (171, 104), (170, 99)]),
                (ink.pale, [(177, 95), (180, 95), (182, 100), (179, 104), (173, 104), (174, 99)]),
                (ink.pale, [(152, 100.6), (156, 100), (158, 104.4), (151, 104.4)]),
                (ink.pale, [(197, 98), (201, 97.6), (203, 102.4), (195, 102.4)]),
            ])
            context.westernEuropeBars(ink.ridge, [[164, 96.8, 5, 4.4], [189, 96.8, 5, 4.2]])
            context.westernEuropeBars(ink.westernEuropeTar, [[166, 97.6, 26, 1.6], [166, 92.4, 26, 0.9]])
            for index in 0..<6 {
                context.westernEuropeBars(ink.westernEuropeTar, [[166 + Double(index) * 5, 92.4, 1, 6]])
            }
        }

        static func ledge(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeShapes([
                (
                    ink.ridge,
                    [
                        (132, 126), (136, 112), (143, 104), (152, 101), (168, 99), (190, 99), (206, 97), (220, 98),
                        (220, 126),
                    ]
                ),
                (ink.deep, [(150, 126), (149, 108), (158, 104), (160, 126)]),
                (ink.deep, [(170, 126), (168, 106), (180, 104), (183, 126)]),
                (ink.deep, [(194, 126), (193, 105), (204, 102), (207, 126)]),
                (
                    ink.leaf,
                    [
                        (134, 116), (140, 104), (150, 99), (166, 98), (190, 98), (206, 95), (220, 96), (220, 101),
                        (208, 100), (205, 104), (200, 101), (190, 102), (185, 107), (182, 102), (168, 102), (164, 107),
                        (160, 103), (152, 104), (145, 108), (141, 116),
                    ]
                ),
                (ink.westernEuropeMeadow, [(140, 104), (150, 99), (166, 98), (166, 100), (152, 101.6), (143, 106)]),
            ])
        }

        static func cascades(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeShapes([
                (ink.mid, [(84, 127), (112, 121), (140, 118), (220, 118), (220, 132), (74, 132)]),
                (ink.slope, [(112, 125), (138, 121), (170, 121), (200, 122), (180, 125), (140, 126)]),
            ])
            for (left, top, width) in [(151.0, 104.0, 7.0), (171.0, 103.0, 10.0), (195.0, 102.0, 8.0)] {
                context.westernEuropeShapes([
                    (
                        ink.pale,
                        [(left, top), (left + width, top), (left + width + 1.4, 121), (left - 1.4, 121)]
                    ),
                    (
                        ink.slope,
                        [
                            (left + width * 0.34, top + 2), (left + width * 0.44, top + 2), (left + width * 0.46, 119),
                            (left + width * 0.3, 119),
                        ]
                    ),
                    (
                        ink.slope,
                        [
                            (left + width * 0.7, top + 5), (left + width * 0.8, top + 5), (left + width * 0.88, 119),
                            (left + width * 0.72, 119),
                        ]
                    ),
                ])
                context.westernEuropeDiscs(
                    ink.pale,
                    [[left - 0.6, 121, 2], [left + width * 0.36, 121.4, 2.6], [left + width * 0.8, 121.2, 2.4]])
            }
        }
    }
#endif
