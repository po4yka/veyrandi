#if os(iOS)
    import SwiftUI

    enum NativeIndiaScene {
        static let gardens: NativeCountryDrawing = { context, ink in
            context.middleEastMold([
                (ink.leaf, [(62, 112), (68, 98), (82, 94), (96, 97), (104, 112)]),
                (ink.leaf, [(186, 112), (194, 96), (210, 90), (232, 92), (236, 112)]),
            ])
            for center in [108.0, 188] { minaret(context, ink, center, top: 46, half: 1.9) }
        }

        static let tomb: NativeCountryDrawing = { context, ink in
            let center = 148.0
            context.middleEastDome(CGPoint(x: center, y: 50), width: 36, height: 35, ink.pale, ink.stone)
            context.middleEastLine(ink.accent, 1.3, [(center, 16), (center, 7)])
            context.disc(CGPoint(x: center, y: 12.4), 1.5, ink.accent)
            context.middleEastBoxes(ink.haze, [[center - 14, 48.6, 28, 9]])
            for side in [-24.0, 24] {
                context.middleEastBoxes(
                    ink.stone,
                    [
                        [center + side - 5, 51, 1.4, 9], [center + side - 0.7, 51, 1.4, 9],
                        [center + side + 3.6, 51, 1.4, 9],
                    ])
                context.dome(center + side, base: 51.6, width: 13, height: 9, side < 0 ? ink.pale : ink.stone)
            }
            context.middleEastBoxes(ink.pale, [[center - 32, 58, 64, 36]])
            context.middleEastBoxes(ink.stone, [[center - 32, 58, 9, 36], [center + 23, 58, 9, 36]])
            context.middleEastBoxes(ink.pale, [[center - 12.6, 51, 25.2, 43]])
            context.middleEastBoxes(
                ink.stone,
                [
                    [center - 12.6, 51, 25.2, 1.2], [center - 12.6, 51, 1, 43], [center + 11.6, 51, 1, 43],
                    [center - 32, 58, 19.4, 1.2], [center + 12.6, 58, 19.4, 1.2],
                ])
            context.fill(.middleEastArch([center - 8.6, 56, 17.2, 38], rise: 12), with: .color(ink.slope))
            context.fill(.middleEastArch([center - 5, 68, 10, 26], rise: 7), with: .color(ink.ridge))
            for side in [-27.6, -17.8, 17.8, 27.6] {
                for top in [62.0, 78] {
                    context.fill(.middleEastArch([center + side - 3, top, 6, 13], rise: 4.4), with: .color(ink.slope))
                    context.fill(
                        .middleEastArch([center + side - 1.8, top + 4, 3.6, 9], rise: 2.8), with: .color(ink.ridge))
                }
            }
            context.middleEastBoxes(ink.pale, [[84, 94, 128, 9]])
            context.middleEastBoxes(ink.stone, [[84, 94, 128, 1.4]])
            context.middleEastArches(ink.haze, [86, 97, 124, 6], count: 20, rise: 0.8)
            for place in [91.0, 205] { minaret(context, ink, place, top: 35, half: 2.6) }
        }

        static let river: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([(ink.roof, [(58, 114), (62, 103), (220, 103), (220, 114)])])
            context.middleEastBoxes(ink.roof.mix(with: ink.deep, by: 0.25), [[61, 105.4, 159, 1]])
            context.middleEastArches(ink.roof.mix(with: ink.deep, by: 0.4), [64, 107.4, 156, 7], count: 22, rise: 0.8)
            for (center, height) in [(72.0, 26.0), (80, 20), (214, 24)] {
                context.cypress(center, base: 103, height: height, ink)
            }
            context.water(top: 113, from: 30, ink)
            context.ground(ink)
        }

        static func boat(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let boat = context.middleEastPlaced(38 + 84 * travel, 126.6)
            boat.middleEastBoxes(ink.deep, [[14, -13, 1, 9], [32, -13, 1, 9]])
            boat.middleEastPaint([
                (ink.pale, [(11, -12), (14, -15.4), (33, -15.4), (36, -12)]),
                (ink.leaf, [(17, -15.4), (20.4, -15.4), (19.4, -12), (15, -12)]),
                (ink.leaf, [(26.6, -15.4), (30, -15.4), (32, -12), (27.6, -12)]),
            ])
            boat.middleEastHull(ink.accent, [0, -8, 47, -9], dip: -2.8, keel: 0, inset: [7, 9])
            boat.middleEastHull(ink.roof, [3.6, -3, 41.6, -3], dip: -3, keel: 0, inset: [3, 3])
        }

        private static func minaret(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ center: Double, top: Double, half: Double
        ) {
            context.middleEastPaint([
                (ink.pale, [(center - half * 0.8, top), (center, top), (center, 95), (center - half * 1.2, 95)]),
                (ink.stone, [(center, top), (center + half * 0.8, top), (center + half * 1.2, 95), (center, 95)]),
            ])
            for part in [0.0, 0.34, 0.68] {
                context.middleEastBoxes(ink.slope, [[center - half * 1.5, top + (95 - top) * part, half * 3, 1.5]])
            }
            context.middleEastBoxes(
                ink.stone, [[center - half, top - 4, 0.9, 4], [center + half - 0.9, top - 4, 0.9, 4]])
            context.dome(center, base: top - 3.6, width: half * 2.8, height: half * 2, ink.pale)
        }
    }

    enum NativeMaldivesScene {
        static let island: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 96, y: 82), radius: 20, ink)
            context.middleEastMold([
                (ink.pale, [(136, 96), (150, 82), (172, 77), (200, 76), (236, 78), (240, 96)])
            ])
            for (center, height, lean) in [
                (166.0, 38.0, -9.0), (178, 50, -5), (190, 44, 6), (203, 56, 4), (214, 40, 7),
            ] {
                context.palm(center, base: 79, height: height, lean: lean, ink)
            }
            for (center, width) in [(172.0, 16.0), (186, 20), (204, 24), (218, 18)] {
                context.middleEastShrub(center, base: 80, width: width, ink.leaf)
            }
        }

        static let lagoon: NativeCountryDrawing = { context, ink in
            for left in [116.0, 124, 132, 140] { context.middleEastBoxes(ink.deep, [[left, 74, 1.2, 12]]) }
            context.middleEastBoxes(ink.deep, [[112, 74, 48, 1.6]])
            context.wall(CGRect(x: 117, y: 64, width: 22, height: 10), ink)
            context.middleEastBoxes(ink.deep, [[121, 67, 4, 7], [128, 67, 3, 3.4]])
            context.middleEastPaint([
                (ink.accent.mix(with: ink.pale, by: 0.3), [(112, 65), (124, 52), (132, 52), (144, 65)]),
                (ink.accent.mix(with: ink.deep, by: 0.15), [(132, 52), (144, 65), (134, 65), (128, 52)]),
            ])
            var sea = Path()
            sea.move(to: CGPoint(x: 26, y: 132))
            sea.addQuadCurve(to: CGPoint(x: 62, y: 83), control: CGPoint(x: 48, y: 88))
            for crest in stride(from: 62.0, to: 222, by: 16) {
                sea.addQuadCurve(to: CGPoint(x: crest + 16, y: 83), control: CGPoint(x: crest + 8, y: 86.4))
            }
            sea.addLine(to: CGPoint(x: 222, y: 132))
            sea.closeSubpath()
            context.fill(sea, with: .color(ink.mid))
            context.middleEastMold([
                (ink.slope, [(126, 140), (142, 118), (158, 106), (176, 92), (200, 88), (238, 87), (240, 140)]),
                (ink.stone, [(160, 140), (172, 122), (190, 112), (212, 108), (238, 106), (240, 140)]),
            ])
            context.middleEastBoxes(ink.pale, [[76, 89, 14, 0.9], [104, 92, 18, 0.9], [138, 90, 12, 0.9]])
        }

        static let reef: NativeCountryDrawing = { context, ink in
            context.middleEastMold([
                (ink.ridge, [(30, 140), (60, 126), (100, 121), (150, 124), (190, 122), (236, 124), (240, 140)])
            ])
            for (center, tall, color) in [
                (84.0, 13.0, ink.roof), (134, 17, ink.accent), (172, 22, ink.roof), (204, 18, ink.accent),
            ] {
                for (lean, share) in [(-0.6, 0.7), (-0.25, 0.94), (0.1, 1.0), (0.5, 0.78)] {
                    context.middleEastLine(
                        color, 2.6,
                        [
                            (center, 129), (center + lean * tall * 0.4, 129 - tall * share * 0.5),
                            (center + lean * tall, 129 - tall * share),
                        ])
                }
            }
            for (center, width, color) in [
                (108.0, 14.0, ink.leaf), (152, 16, ink.leaf), (188, 17, ink.pale), (214, 15, ink.leaf),
            ] {
                context.middleEastShrub(center, base: 130, width: width, color)
            }
            for (left, top, color) in [
                (158.0, 102.0, ink.accent), (168, 107, ink.accent), (178, 100, ink.accent), (148, 109, ink.pale),
                (196, 100, ink.roof),
            ] {
                context.middleEastMold([
                    (color, [(left - 3.4, top), (left, top - 2), (left + 3, top), (left, top + 2)])
                ])
                context.middleEastPaint([
                    (color, [(left - 2.6, top), (left - 5.6, top - 2.2), (left - 5.6, top + 2.2)])
                ])
            }
            context.ground(ink)
        }

        static func manta(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let ray = context.middleEastPlaced(68 + 42 * travel, 112 - 6 * sin(travel * .pi)),
                beat = cos((1 - travel) * .pi * 10)
            ray.middleEastLine(ink.deep, 0.9, [(-10, 1), (-20, 2.4), (-29, 0.6)])
            ray.middleEastMold([
                (
                    ink.ridge,
                    [(8, -1), (2, -6 * beat - 2), (-5, -13 * beat - 1), (-8, -12 * beat), (-7, -4 * beat), (-9, 0)]
                ),
                (ink.deep, [(14, -2.6), (17, 0), (13, 2.8), (4, 4), (-5, 3), (-11, 1), (-5, -2.6), (4, -4)]),
                (
                    ink.deep,
                    [(9, 0), (4, 6 * beat + 2), (-3, 14 * beat + 2), (-8, 13 * beat + 1), (-6, 5 * beat + 1), (-9, 1)]
                ),
                (ink.pale, [(8, 1), (12, 2), (6, 3.6), (-2, 3), (-4, 1.6)]),
            ])
            ray.middleEastLine(ink.deep, 1.5, [(14, -1.6), (18, -2.4), (20, -0.4)])
            ray.middleEastLine(ink.deep, 1.5, [(13.6, 1.8), (17.4, 3), (19.6, 1.8)])
            ray.disc(CGPoint(x: 13, y: -1), 0.8, ink.pale)
        }
    }
#endif
