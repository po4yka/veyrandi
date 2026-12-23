#if os(iOS)
    import SwiftUI

    enum NativeBangladeshScene {
        static let garden: NativeCountryDrawing = { context, ink in
            let dark = ink.leaf.mix(with: ink.deep, by: 0.35)
            context.cloud(58, 34, width: 40, ink)
            context.middleEastMold([
                (dark, [(66, 118), (68, 100), (80, 90), (94, 88), (108, 96), (112, 118)]),
                (dark, [(196, 118), (198, 90), (210, 80), (230, 78), (238, 118)]),
            ])
            context.palm(80, base: 116, height: 48, lean: -4, ink)
            context.palm(94, base: 116, height: 36, lean: 3, ink)
            context.palm(212, base: 112, height: 58, lean: 3, ink)
        }

        static let palace: NativeCountryDrawing = { context, ink in
            let light = ink.roof.mix(with: ink.pale, by: 0.4), shade = ink.roof.mix(with: ink.deep, by: 0.1),
                center = 154.0
            context.middleEastBoxes(light, [[96, 66, 116, 48]])
            context.middleEastBoxes(shade, [[132, 60, 44, 54]])
            context.middleEastBoxes(light, [[134, 58, 40, 56], [92, 62, 14, 52], [202, 62, 14, 52]])
            for (left, wide) in [(107.0, 26.0), (175, 26)] {
                context.middleEastArches(ink.pale, [left, 70, wide, 16], count: 4, rise: 0.8)
                context.middleEastArches(ink.ridge, [left, 92, wide, 20], count: 4, rise: 0.8)
            }
            for left in [94.0, 204] {
                context.middleEastArches(ink.ridge, [left, 71, 10, 14], count: 1, rise: 0.8)
                context.middleEastArches(ink.ridge, [left, 94, 10, 18], count: 1, rise: 0.8)
            }
            context.middleEastArches(ink.pale, [136, 67, 36, 19], count: 3, rise: 0.9)
            context.middleEastArches(ink.deep, [136, 91, 36, 23], count: 3, rise: 0.9)
            context.middleEastBoxes(
                ink.pale,
                [
                    [94, 88, 120, 2], [94, 65.4, 120, 1.8], [91, 60, 16, 2.4], [201, 60, 16, 2.4], [132, 56, 44, 2.6],
                    [94, 112, 120, 3],
                ])
            context.middleEastMerlons(light, from: 107, to: 133, top: 66, step: 5)
            context.middleEastMerlons(light, from: 175, to: 201, top: 66, step: 5)
            context.middleEastPaint([
                (ink.pale, [(132, 57), (center, 49), (176, 57)]), (shade, [(140, 56), (center, 51), (168, 56)]),
            ])
            context.middleEastBoxes(light, [[141, 40, 26, 12]])
            context.middleEastArches(ink.ridge, [142, 42.4, 24, 9], count: 4, rise: 0.8)
            context.middleEastBoxes(ink.pale, [[139.4, 38.4, 29.2, 2.2]])
            context.middleEastDome(
                CGPoint(x: center, y: 39), width: 28, height: 22, ink.roof, ink.roof.mix(with: ink.deep, by: 0.3))
            context.middleEastLine(ink.accent, 1.3, [(center, 17), (center, 9)])
            context.disc(CGPoint(x: center, y: 14), 1.6, ink.accent)
        }

        static let ghat: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([(ink.leaf, [(56, 122), (66, 114), (220, 114), (220, 122)])])
            for step in 0..<4 {
                let drop = Double(step) * 2.2, half = 18 + Double(step) * 3
                context.middleEastBoxes(
                    step.isMultiple(of: 2) ? ink.pale : ink.stone, [[154 - half, 111 + drop, half * 2, 2.3]])
            }
            context.water(top: 118, from: 28, ink)
            for (center, width) in [(196.0, 12.0), (206, 9), (92, 10)] {
                context.middleEastShrub(center, base: 128, width: width, ink.leaf)
            }
            context.ground(ink)
        }

        static func nouka(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let boat = context.middleEastPlaced(36 + 70 * travel, 127), reed = ink.accent.mix(with: ink.pale, by: 0.45)
            boat.middleEastLine(ink.deep, 1.1, [(8, -6), (-4, 0)])
            boat.middleEastMold([(reed, [(16, -4), (17, -13), (24, -17), (34, -17), (41, -13), (42, -4)])])
            boat.middleEastPaint([(ink.deep, [(38, -5), (38.6, -11), (41, -12), (42, -5)])])
            for left in [21.0, 26.6, 32.2] { boat.middleEastBoxes(ink.accent, [[left, -16.4, 1.4, 12]]) }
            boat.middleEastPaint([
                (
                    ink.roof.mix(with: ink.deep, by: 0.4),
                    [
                        (-2, -14), (4, -8), (14, -5), (30, -4.4), (46, -5.6), (56, -10), (62, -17), (59, -7),
                        (52, -1.6),
                        (44, 0), (14, 0), (4, -3), (0, -8),
                    ]
                ),
                (
                    ink.accent,
                    [
                        (-2, -14), (4, -8), (14, -5), (30, -4.4), (46, -5.6), (56, -10), (62, -17), (56, -8),
                        (46, -3.6), (30, -2.4), (14, -3), (3.4, -6),
                    ]
                ),
            ])
        }
    }

    enum NativeSriLankaScene {
        static let jungle: NativeCountryDrawing = { context, ink in
            context.cloud(66, 40, width: 38, ink)
            context.fill(.hill(38...180, peak: CGPoint(x: 104, y: 42)), with: .color(ink.haze))
            context.fill(.hill(140...290, peak: CGPoint(x: 210, y: 56)), with: .color(ink.stone))
        }

        static let rock: NativeCountryDrawing = { context, ink in
            let light = ink.roof.mix(with: ink.pale, by: 0.4), shade = ink.roof.mix(with: ink.deep, by: 0.3)
            context.middleEastBoxes(shade, [[128, 24, 34, 8], [170, 25, 18, 8]])
            context.middleEastBoxes(light, [[128, 24, 34, 1.6], [134, 20, 18, 5]])
            context.middleEastShrub(122, base: 34, width: 14, ink.leaf)
            context.middleEastShrub(166, base: 32, width: 11, ink.leaf)
            context.middleEastShrub(192, base: 34, width: 13, ink.leaf)
            context.middleEastPaint([
                (
                    ink.roof,
                    [
                        (108, 124), (105, 100), (108, 78), (104, 58), (107, 44), (116, 34), (134, 30), (160, 31),
                        (186, 30), (199, 38), (204, 54), (200, 76), (205, 98), (208, 124),
                    ]
                ),
                (
                    light,
                    [
                        (108, 124), (105, 100), (108, 78), (104, 58), (107, 44), (116, 34), (134, 30), (126, 50),
                        (130, 72), (122, 96), (126, 124),
                    ]
                ),
                (
                    shade,
                    [
                        (186, 30), (199, 38), (204, 54), (200, 76), (205, 98), (208, 124), (184, 124), (188, 96),
                        (180, 68), (186, 48),
                    ]
                ),
            ])
            context.middleEastMold([
                (shade, [(140, 31), (144, 31), (145, 56), (142, 76), (139, 54)]),
                (shade, [(152, 31), (157, 31), (159, 66), (154, 90), (151, 60)]),
                (shade, [(168, 31), (171, 31), (172, 50), (169, 62), (167, 48)]),
            ])
            paws(context, ink)
        }

        private static func paws(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.middleEastPaint([(ink.stone, [(150, 124), (152, 98), (162, 98), (164, 124)])])
            for side in [-1.0, 1.0] {
                let paw = 157 + side * 15.4
                context.middleEastMold([
                    (
                        ink.stone,
                        [
                            (paw - 9, 124), (paw - 9.4, 109), (paw - 6, 103), (paw + 6, 103), (paw + 9.4, 109),
                            (paw + 9, 124),
                        ]
                    )
                ])
                for toe in [-6.0, 0, 6] {
                    context.fill(
                        Path(ellipseIn: CGRect(x: paw + toe - 3.2, y: 109, width: 6.4, height: 11)),
                        with: .color(ink.pale))
                    context.middleEastBoxes(ink.ridge, [[paw + toe - 0.6, 114.4, 1.2, 3.4]])
                }
            }
            for step in 0..<7 { context.middleEastBoxes(ink.ridge, [[152, 101 + Double(step) * 3, 10, 0.9]]) }
        }

        static let trees: NativeCountryDrawing = { context, ink in
            let dark = ink.leaf.mix(with: ink.deep, by: 0.4)
            for (center, width) in [(92.0, 38.0), (118, 34), (194, 40), (216, 44)] {
                context.middleEastShrub(center, base: 124, width: width, dark)
            }
            context.middleEastPaint([(ink.leaf, [(34, 132), (58, 121), (220, 117), (220, 132)])])
            context.palm(202, base: 124, height: 46, lean: 5, ink)
            context.palm(192, base: 124, height: 32, lean: -4, ink)
            for (center, width) in [(180.0, 18.0), (212, 24)] {
                context.middleEastShrub(center, base: 130, width: width, dark)
            }
            context.ground(ink)
        }

        static func elephant(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeMiddleEastAnimals.elephant(
                context.middleEastPlaced(34 + 52 * travel, 128.6), ink, stride: travel * 18)
        }
    }
#endif
