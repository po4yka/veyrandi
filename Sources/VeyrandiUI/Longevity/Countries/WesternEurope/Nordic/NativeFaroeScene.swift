#if os(iOS)
    import SwiftUI

    enum NativeFaroeScene {
        static let island: [(Double, Double)] = [
            (124, 106), (127, 90), (128.4, 72), (131, 54), (134, 40), (137, 29), (139.6, 32), (142.6, 21), (146, 26),
            (149, 16), (152.4, 23.4), (155.4, 20), (159, 29), (162, 26.4), (166, 37), (173, 49), (184, 63), (196, 78),
            (208, 91), (220, 99), (220, 108), (124, 108),
        ]

        static let stacks: NativeCountryDrawing = { context, ink in
            context.water(top: 104, from: 20, ink)
            drangarnir(context, ink)
            context.westernEuropeShape(ink.leaf, island)
            var rock = context
            rock.clip(to: .polygon(island))
            tindholmur(rock, ink)
            context.westernEuropeBars(ink.pale, [[122, 106.6, 40, 1.2], [76, 105.4, 40, 1.2]])
        }

        static func drangarnir(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeShapes([
                (
                    ink.mid,
                    [
                        (76, 106), (77.4, 84), (80, 66), (84, 59), (90, 64), (97, 73), (105, 84), (111, 94), (113, 106),
                        (106, 106), (104, 97), (99, 91), (95, 97), (94, 106),
                    ]
                ),
                (ink.leaf, [(84, 59), (90, 64), (97, 73), (105, 84), (111, 94), (104, 90), (95, 79), (87, 68)]),
                (
                    ink.ridge,
                    [(87, 70), (95, 80), (104, 91), (111, 95), (113, 106), (106, 106), (104, 97), (99, 91), (93, 88)]
                ),
                (ink.ridge, [(80, 66), (84, 59), (86, 70), (84, 88), (86, 106), (81, 106), (80, 86)]),
                (ink.mid, [(116, 106), (117, 95), (119.6, 88), (122.4, 95), (123.6, 106)]),
                (ink.ridge, [(119.6, 88), (122.4, 95), (123.6, 106), (120, 106), (119, 97)]),
            ])
            context.westernEuropeBars(ink.slope, [[78, 76, 5, 1], [77.4, 86, 6, 1], [77, 95, 7, 1]])
        }

        static func tindholmur(_ rock: GraphicsContext, _ ink: NativeCountryInk) {
            rock.westernEuropeShapes([
                (
                    ink.mid,
                    [
                        (120, 108), (130, 14), (138, 27), (142, 19), (148.4, 14), (155, 19), (161.4, 26), (160, 42),
                        (157, 52), (160, 64), (156, 76), (160, 88), (157, 108),
                    ]
                ),
                (
                    ink.ridge,
                    [
                        (142, 21), (145.4, 29), (145, 44), (149, 60), (146, 78), (150, 108), (140, 108), (138, 70),
                        (141, 48),
                    ]
                ),
                (
                    ink.ridge,
                    [(148.4, 16), (152, 27), (155, 21), (156, 34), (153, 48), (157, 62), (152, 70), (150, 46)]
                ),
                (
                    ink.slope,
                    [(131, 54), (134, 40), (137, 29), (138, 42), (135, 58), (136, 80), (133, 108), (124, 108)]
                ),
                (
                    ink.westernEuropeForest,
                    [
                        (161.4, 28), (165, 38), (173, 49), (184, 63), (180, 66), (172, 58), (174, 74), (166, 66),
                        (168, 88),
                        (160, 82), (160, 64), (157, 52), (160, 42),
                    ]
                ),
                (
                    ink.westernEuropeForest,
                    [(184, 82), (198, 88), (210, 98), (220, 102), (220, 108), (180, 108), (188, 98)]
                ),
            ])
            for (top, left, width) in [
                (46.0, 130.0, 12.0), (58.0, 128.0, 26.0), (70.0, 126.0, 30.0), (82.0, 124.0, 34.0), (94.0, 122.0, 36.0),
            ] {
                rock.westernEuropeShape(
                    ink.slope, [(left, top + 2), (left + width, top), (left + width, top + 1.1), (left, top + 3.1)])
            }
        }

        static func puffin(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 14 + 72 * travel, y: 64 - 32 * travel + sin(travel * 9) * 1.6)
            local.rotate(by: .degrees(-10 + 4 * travel))
            let flap = cos(travel * 10 * .pi)
            wing(local, ink.ridge, root: 3, lift: flap)
            local.westernEuropeShape(ink.accent, [(-12, 0.6), (-19, 0.4), (-17.4, 2), (-18.6, 3.8), (-11, 3)])
            local.westernEuropeCurve(
                ink.deep, [(-15, -0.4), (-6, -5), (4, -6), (11, -5.4), (15, -2), (10, 1.6), (0, 2), (-10, 2.4)])
            local.westernEuropeCurve(
                ink.pale, [(-12, 1.6), (-4, 0.4), (6, 0.2), (9, 2.2), (4, 5), (-4, 5.2), (-10, 3.6)])
            local.westernEuropeCurve(ink.deep, [(5, -5.6), (8.4, -4), (8.6, 1), (6, 2.6), (3.4, 0)])
            local.westernEuropeCurve(ink.pale, [(9.6, -4.6), (13, -4.8), (15.4, -2), (13.6, 1), (10.2, 0.6)])
            local.westernEuropeShapes([
                (ink.slope, [(14, -4.8), (16.2, -5.2), (16.4, 0.8), (14, 0.6)]),
                (ink.accent, [(16.2, -5.4), (19.4, -4), (21.6, -0.4), (16.4, 1)]),
                (ink.roof, [(18, -4.8), (19.4, -4), (21.6, -0.4), (18.2, 0.5)]),
            ])
            local.disc(CGPoint(x: 12.4, y: -2.4), 0.9, ink.deep)
            wing(local, ink.ridge.mix(with: ink.deep, by: 0.45), root: -1, lift: flap)
        }

        static func wing(_ local: GraphicsContext, _ color: Color, root: Double, lift: Double) {
            let tip = -2 - 19 * lift, sweep = -7 - 2 * abs(lift)
            local.westernEuropeCurve(
                color,
                [
                    (root + 5.4, -3.4), (root + 4.4, tip * 0.5), (root + sweep * 0.4, tip * 0.88), (root + sweep, tip),
                    (root + sweep * 0.9, tip * 0.78), (root - 3, tip * 0.36), (root - 4.4, -2),
                ])
        }
    }
#endif
