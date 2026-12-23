#if os(iOS)
    import SwiftUI

    enum NativeAfghanistanScene {
        static let valley: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([
                (
                    ink.slope,
                    [
                        (34, 132), (54, 100), (68, 84), (76, 88), (94, 56), (102, 62), (116, 38), (128, 58), (138, 84),
                        (160, 132),
                    ]
                ),
                (ink.stone, [(116, 38), (102, 62), (94, 56), (76, 88), (92, 80), (100, 92), (110, 70)]),
                (ink.mid, [(116, 38), (128, 58), (138, 84), (160, 132), (112, 132), (120, 96), (112, 74)]),
                (
                    ink.mid,
                    [
                        (136, 132), (146, 92), (162, 66), (170, 70), (188, 30), (198, 40), (212, 18), (220, 26),
                        (220, 132),
                    ]
                ),
                (
                    ink.ridge,
                    [(188, 30), (198, 40), (194, 62), (204, 90), (192, 132), (172, 132), (182, 90), (178, 62)]
                ),
                (ink.ridge, [(212, 18), (220, 26), (220, 132), (210, 132), (214, 84), (206, 52)]),
                (
                    ink.pale,
                    [
                        (188, 30), (198, 40), (212, 18), (220, 26), (220, 40), (212, 34), (204, 50), (196, 46),
                        (188, 52), (182, 44),
                    ]
                ),
            ])
        }

        static let minaret: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([
                (ink.pale, [(134, 122), (136, 104), (160, 104), (162, 122)]),
                (ink.stone, [(150, 104), (160, 104), (162, 122), (151, 122)]),
                (ink.pale, [(137, 104), (140.4, 52), (155.6, 52), (159, 104)]),
                (ink.stone, [(149, 52), (155.6, 52), (159, 104), (149.6, 104)]),
                (ink.pale, [(142.4, 50), (143.6, 30), (152.4, 30), (153.6, 50)]),
                (ink.stone, [(148.6, 30), (152.4, 30), (153.6, 50), (149, 50)]),
                (ink.slope, [(138.4, 49), (157.6, 49), (155.6, 54), (140.4, 54)]),
                (ink.slope, [(142, 28), (154, 28), (152.6, 31.4), (143.4, 31.4)]),
            ])
            for row in 0..<4 {
                let top = 66 + Double(row) * 9.6, grow = Double(row) * 0.5
                for center in [143.4 - grow, 148, 152.6 + grow] {
                    context.middleEastPaint([
                        (
                            ink.slope,
                            [(center, top), (center + 1.8, top + 4), (center, top + 8), (center - 1.8, top + 4)]
                        )
                    ])
                }
            }
            context.middleEastBoxes(ink.mid, [[139.8, 58, 16.4, 3], [143, 40, 10, 2.4], [136, 109, 24, 1.6]])
            context.middleEastBoxes(ink.pale, [[144.4, 16, 7.2, 12]])
            context.middleEastArches(ink.deep, [144.4, 18.4, 7.2, 9.6], count: 2, rise: 0.8)
            context.dome(148, base: 16.4, width: 8.4, height: 6.4, ink.stone)
        }

        static let river: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([
                (ink.ridge, [(40, 132), (60, 120), (96, 116), (128, 118), (176, 114), (220, 108), (220, 132)]),
                (ink.mid, [(56, 132), (92, 123), (140, 121), (220, 119), (220, 132)]),
            ])
            context.middleEastBoxes(ink.pale, [[96, 125.4, 16, 0.9], [142, 124, 20, 0.9], [180, 126, 16, 0.9]])
            for (center, height) in [(180.0, 38.0), (189, 50), (199, 44), (209, 56), (218, 46)] {
                context.middleEastBoxes(ink.deep, [[center - 0.8, 108, 1.6, 10]])
                context.cypress(center, base: 113, height: height * 0.92, ink)
            }
            context.ground(ink)
        }

        static func kite(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let place = CGPoint(x: 62 + 38 * travel + 6 * sin(travel * 8), y: 90 - 62 * travel)
            context.middleEastLine(
                ink.ridge, 0.8, [(place.x, place.y), (74 + 6 * travel, (place.y + 126) / 2 + 10), (66, 124)])
            var tilted = context.middleEastPlaced(place.x, place.y)
            tilted.rotate(by: .radians(0.3 * sin(travel * 11) - 0.2))
            tilted.middleEastPaint([
                (ink.accent, [(0, -12), (11, 0), (0, 0)]), (ink.roof, [(0, -12), (0, 0), (-11, 0)]),
                (ink.roof, [(11, 0), (0, 12), (0, 0)]), (ink.accent, [(0, 0), (0, 12), (-11, 0)]),
                (ink.pale, [(0, -4), (3.6, 0), (0, 4), (-3.6, 0)]),
                (ink.accent, [(0, 11), (3.4, 18), (0, 16.4), (-3.4, 18)]),
            ])
        }
    }

    enum NativePakistanScene {
        static let cones: NativeCountryDrawing = { context, ink in
            let edge: [(Double, Double)] = [
                (68, 94), (72, 99), (80, 72), (85, 80), (92, 56), (97, 66), (105, 38), (111, 52), (118, 30), (124, 46),
                (132, 17), (139, 36), (145, 26), (151, 42), (160, 11), (168, 32), (174, 23), (181, 44), (190, 28),
                (197, 48), (207, 36), (216, 54), (226, 44),
            ]
            context.middleEastPaint([(ink.slope, [(36, 132), (58, 106)] + edge + [(226, 132)])])
            for index in stride(from: 0, to: edge.count - 1, by: 2) {
                let peak = edge[index], notch = edge[index + 1], drop = notch.1 - peak.1
                context.middleEastPaint([
                    (
                        ink.mid,
                        [
                            peak, notch, (notch.0 + 3, notch.1 + 26), (peak.0 + 4, notch.1 + 44),
                            (peak.0 - 1, notch.1 + 12),
                        ]
                    ),
                    (
                        ink.pale,
                        [
                            peak, (peak.0 + (notch.0 - peak.0) * 0.6, peak.1 + drop * 0.6),
                            (peak.0 + 1, peak.1 + drop * 0.5), (peak.0 - drop * 0.16, peak.1 + drop * 0.8),
                            (peak.0 - drop * 0.2, peak.1 + drop * 0.56),
                        ]
                    ),
                ])
            }
        }

        static let valley: NativeCountryDrawing = { context, ink in
            context.middleEastMold([
                (ink.ridge, [(48, 140), (76, 112), (112, 100), (150, 104), (190, 92), (234, 86), (240, 140)]),
                (ink.leaf, [(108, 140), (128, 114), (160, 109), (200, 104), (236, 102), (240, 140)]),
            ])
            for (center, base, height) in [
                (150.0, 116.0, 26.0), (158, 115, 34), (167, 115, 28), (196, 112, 36), (205, 111, 42), (214, 111, 34),
            ] { context.cypress(center, base: base, height: height, ink) }
            context.middleEastBoxes(ink.pale, [[174, 101, 16, 14]])
            context.middleEastBoxes(ink.stone, [[184, 101, 6, 14]])
            context.middleEastBoxes(ink.deep, [[172, 99.6, 20, 2], [177, 106, 3.4, 3.4]])
        }

        static let road: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([(ink.mid, [(34, 132), (46, 119), (220, 119), (220, 132)])])
            for left in stride(from: 54.0, to: 220, by: 14) {
                context.middleEastBoxes(ink.pale, [[left, 115.6, 5, 4]])
                context.middleEastBoxes(ink.stone, [[left + 3.4, 115.6, 1.6, 4]])
            }
            context.ground(ink)
        }

        static func truck(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let truck = context.middleEastPlaced(38 + 64 * travel, 128.4)
            truck.middleEastPaint([
                (ink.accent, [(0, -30), (38, -30), (38, -7), (0, -7)]),
                (ink.accent, [(34, -30), (36, -38), (52, -35), (50, -26), (38, -25)]),
                (ink.roof, [(38, -25), (50, -25), (52.6, -15), (52.6, -6), (38, -6)]),
                (ink.pale, [(40.4, -23), (48.4, -23), (50.4, -15.6), (40.4, -15.6)]),
                (ink.leaf, [(36.4, -35), (50.6, -32.6), (50, -29.4), (36, -31.6)]),
            ])
            truck.middleEastBoxes(ink.roof, [[0, -30, 38, 3], [0, -10, 38, 3]])
            truck.middleEastBoxes(ink.leaf, [[1.4, -25.6, 11, 14], [25.4, -25.6, 11, 14]])
            truck.middleEastBoxes(ink.mid, [[13.6, -25.6, 10.6, 14]])
            for center in [6.9, 18.9, 30.9] {
                truck.disc(CGPoint(x: center, y: -18.6), 4, ink.pale)
                truck.disc(CGPoint(x: center, y: -18.6), 2.2, ink.accent)
            }
            for index in 0..<7 {
                truck.middleEastPaint([
                    (
                        ink.pale,
                        [
                            (1 + Double(index) * 5.4, -27), (3.7 + Double(index) * 5.4, -30),
                            (6.4 + Double(index) * 5.4, -27),
                        ]
                    )
                ])
            }
            for index in 0..<9 { truck.middleEastBoxes(ink.stone, [[1.6 + Double(index) * 4.1, -7, 0.9, 3.4]]) }
            truck.middleEastBoxes(ink.pale, [[50.6, -11, 2.4, 3], [38, -13.6, 14.4, 1.4]])
            for center in [9.0, 17, 45] {
                truck.disc(CGPoint(x: center, y: -3.6), 4, ink.deep)
                truck.disc(CGPoint(x: center, y: -3.6), 1.6, ink.pale)
            }
        }
    }
#endif
