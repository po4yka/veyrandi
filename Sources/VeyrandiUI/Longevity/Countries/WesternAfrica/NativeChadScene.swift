#if os(iOS)
    import SwiftUI

    enum NativeChadScene {
        static let desert: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 146, y: 78), radius: 14, ink)
            for (left, top, width) in [(56.0, 96.0, 22.0), (118.0, 98.0, 26.0), (150.0, 90.0, 24.0)] {
                context.westAfricaShape(
                    ink.slope,
                    [
                        (left - 5, 128), (left, top + 8), (left + 3, top), (left + width - 4, top + 1),
                        (left + width, top + 10), (left + width + 6, 128),
                    ])
            }
        }

        static let arch: NativeCountryDrawing = { context, ink in
            let outer: [(Double, Double)] = [
                (80, 134), (86, 110), (83, 90), (88, 68), (92, 46), (100, 30), (114, 20), (138, 13), (164, 12),
                (190, 17),
                (212, 16), (236, 24), (236, 134),
            ]
            let hole: [(Double, Double)] = [
                (108, 138), (112, 112), (109, 92), (114, 70), (124, 52), (140, 41), (156, 43), (168, 58), (174, 80),
                (173, 104), (180, 138),
            ]
            var shape = Path.westAfricaCurve(outer)
            shape.addPath(.westAfricaCurve(hole))
            context.fill(shape, with: .color(ink.roof), style: FillStyle(eoFill: true))
            var clipped = context
            clipped.clip(to: shape, style: FillStyle(eoFill: true))
            clipped.westAfricaCurve(
                ink.westAfricaClayShade,
                [(150, 40), (160, 34), (176, 50), (186, 76), (186, 104), (196, 138), (170, 138), (166, 90), (164, 60)])
            clipped.westAfricaCurve(
                ink.westAfricaClayShade,
                [(212, 10), (206, 40), (214, 74), (206, 104), (214, 138), (240, 138), (240, 10)])
            for (level, drift) in [(27.0, 2.0), (50.0, -2.0), (72.0, 2.0), (92.0, -1.0), (110.0, 2.0)] {
                clipped.westAfricaShape(
                    ink.westAfricaClay,
                    [
                        (76, level + drift), (112, level), (150, level - drift), (194, level + drift), (206, level),
                        (206, level + 2), (190, level + drift + 2.6), (150, level - drift + 2.2), (112, level + 2.8),
                        (76, level + drift + 2),
                    ])
            }
            for points in [
                [(98.0, 40.0), (96.0, 60.0), (92.0, 82.0)], [(192.0, 30.0), (194.0, 48.0), (190.0, 64.0)],
                [(98.0, 84.0), (98.0, 104.0), (94.0, 122.0)],
            ] {
                clipped.westAfricaLine(ink.westAfricaClayShade, 1.6, points)
            }
        }

        static let sand: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.haze, [(26, 142), (62, 122), (104, 116), (140, 121), (180, 115), (236, 112), (236, 142)])
            context.westAfricaCurve(
                ink.stone, [(104, 116), (116, 119), (112, 125), (126, 132), (166, 132), (138, 121)])
            for (left, base) in [(150.0, 127.0), (176.0, 124.0), (200.0, 128.0), (210.0, 122.0)] {
                for blade in 0..<5 {
                    let shift = Double(blade) - 2
                    context.westAfricaShape(
                        ink.leaf,
                        [
                            (left - 0.8 + shift, base), (left + shift * 2.4, base - 8 + abs(shift)),
                            (left + 0.8 + shift, base),
                        ])
                }
            }
            context.ground(ink)
        }

        static func oryx(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let local = context.westAfricaLocal(22 + 34 * travel, 129, scale: 1.08)
            local.westAfricaLegs(ink.slope, [(6, -12, 2.4), (23, -12, 0.7)], width: 2.2, reach: 2.6, travel)
            local.westAfricaLegs(ink.stone, [(3, -13, 0.4), (25, -13, 2.9)], width: 2.5, reach: 2.6, travel)
            local.westAfricaCurve(
                ink.stone,
                [
                    (0.4, -17), (5, -20.6), (15, -20), (23, -21.6), (27, -20), (27, -12.6), (20, -10.4), (10, -10),
                    (2, -11),
                ])
            local.westAfricaCurve(
                ink.westAfricaThatchShade,
                [
                    (18, -20.6), (24, -23.4), (28.4, -29), (33.4, -28), (33.4, -23.6), (29.4, -17.4), (26, -11.6),
                    (20.6, -13),
                ])
            local.westAfricaCurve(
                ink.pale, [(29.4, -28.6), (32.6, -29.8), (39.4, -24.6), (38.2, -22.8), (33.4, -23.6), (30.4, -25.4)])
            local.westAfricaShape(ink.westAfricaThatchShade, [(33, -28.2), (36, -26.4), (34.4, -24)])
            local.westAfricaLine(ink.deep, 1.5, [(31, -29), (28, -37), (21, -43.4), (12, -46)])
            local.westAfricaShape(ink.stone, [(29.6, -28), (26.4, -30.4), (28.6, -26.6)])
            local.westAfricaLine(ink.deep, 1, [(0.6, -17), (-1.4, -13), (-1, -8)])
        }
    }
#endif
