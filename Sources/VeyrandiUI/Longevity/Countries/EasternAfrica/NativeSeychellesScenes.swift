#if os(iOS)
    import SwiftUI

    enum NativeSeychellesScene {
        static let lagoon: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 104, y: 64), radius: 16, ink)
            context.fill(.hill(40...140, peak: CGPoint(x: 92, y: 42)), with: .color(ink.slope))
            context.fill(.hill(74...150, peak: CGPoint(x: 112, y: 34)), with: .color(ink.mid))
            context.water(top: 108, from: 26, ink)
        }

        static let boulders: NativeCountryDrawing = { context, ink in
            for (center, height, lean) in [(182.0, 92.0, -34.0), (194.0, 84.0, 16.0), (164.0, 62.0, -28.0)] {
                context.palm(center, base: 112, height: height, lean: lean, ink)
            }
            for (left, top, radius) in [(150.0, 88.0, 12.0), (166.0, 80.0, 14.0), (214.0, 74.0, 14.0)] {
                context.disc(CGPoint(x: left, y: top), radius, ink.easternAfricaBush)
            }
            rock(
                context, ink,
                [
                    (164, 128), (163, 104), (170, 82), (182, 68), (198, 64), (214, 70), (226, 88), (228, 128),
                ], grooves: [180, 197, 212])
            rock(
                context, ink,
                [(122, 128), (121, 110), (127, 94), (138, 85), (152, 86), (164, 97), (171, 112), (170, 128)],
                grooves: [137, 151])
            rock(
                context, ink, [(100, 128), (100, 117), (106, 109), (115, 108), (124, 114), (128, 128)],
                grooves: [112])
        }

        private static func rock(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ outline: [(Double, Double)], grooves: [Double]
        ) {
            let shape = Path.easternAfricaCurve(outline)
            let left = outline[0].0, right = outline[outline.count - 1].0, crest = outline.map(\.1).min() ?? 0
            context.fill(shape, with: .color(ink.pale))
            var face = context
            face.clip(to: shape)
            face.fill(
                .easternAfricaCurve([
                    (left + (right - left) * 0.62, crest - 8), (left + (right - left) * 0.7, crest + 16),
                    (left + (right - left) * 0.58, crest + 36), (left + (right - left) * 0.64, 140), (right + 20, 140),
                    (right + 20, crest - 8),
                ]), with: .color(ink.stone))
            for (index, groove) in grooves.enumerated() {
                let start = crest + (index.isMultiple(of: 2) ? 5 : 22)
                let lean = (groove - (left + right) / 2) * 0.16
                face.fill(
                    .easternAfricaCurve([
                        (groove - lean, start), (groove + 2.2, start + 10), (groove + lean + 2.8, 128),
                        (groove + lean - 1.2, 128), (groove - 0.8, start + 13),
                    ]), with: .color(ink.mid))
            }
        }

        static let beach: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([
                    (36, 138), (66, 125), (100, 121), (150, 122), (232, 119), (232, 138),
                ]), with: .color(ink.easternAfricaStraw))
            context.disc(CGPoint(x: 206, y: 127), 4, ink.easternAfricaBush)
            context.disc(CGPoint(x: 212, y: 127), 4, ink.easternAfricaBush)
            context.ground(ink)
        }

        static func tortoise(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let tortoise = context.easternAfricaPlaced(52 + 62 * travel, 129, scale: 1.1)
            let step = NativeEasternAfricaGait.step(travel, 1.2), skin = ink.ridge
            tortoise.easternAfricaLegs([(10, -7, 5), (24, -7, 5)], step: step, ink.deep)
            tortoise.fill(
                .easternAfricaCurve([
                    (24, -9), (30, -13), (33, -18.6), (37, -20.6), (40.6, -18), (39.6, -15), (36, -14.6), (32, -7),
                    (26, -6),
                ]), with: .color(skin))
            tortoise.easternAfricaLegs([(6, -8, 5.6), (27, -8, 5.6)], step: -step, skin)
            let shell = Path.easternAfricaDome(16, base: -6, width: 33, height: 18)
            tortoise.fill(shell, with: .color(ink.accent))
            var plates = tortoise
            plates.clip(to: shell)
            for (center, top, half) in [
                (6.0, -18.0, 4.4), (16.0, -22.0, 4.8), (26.0, -18.0, 4.4), (2.0, -10.0, 3.6), (11.0, -11.6, 4.0),
                (21.0, -11.6, 4.0), (30.4, -10.0, 3.6),
            ] {
                plates.fill(
                    .polygon([
                        (center - half * 0.6, top), (center + half * 0.6, top), (center + half, top + 4),
                        (center + half * 0.6, top + 8), (center - half * 0.6, top + 8), (center - half, top + 4),
                    ]), with: .color(ink.roof))
            }
            tortoise.fill(.box(-0.6, -7.6, 33.4, 2), with: .color(ink.roof.mix(with: ink.deep, by: 0.4)))
            tortoise.disc(CGPoint(x: 37.8, y: -18.2), 0.8, ink.pale)
        }
    }

    enum NativeMayotteScene {
        static let choungui: NativeCountryDrawing = { context, ink in
            context.cloud(74, 46, width: 30, ink)
            context.fill(.hill(48...170, peak: CGPoint(x: 100, y: 44)), with: .color(ink.slope))
            let cone = Path.easternAfricaCurve([
                (74, 138), (104, 112), (128, 92), (142, 68), (151, 44), (159, 27), (167, 25), (174, 38), (182, 62),
                (196, 84), (214, 100), (240, 112), (240, 140),
            ])
            context.easternAfricaShade(cone, ink.leaf, from: 300, ink.leaf)
            var side = context
            side.clip(to: cone)
            side.fill(
                .easternAfricaCurve([
                    (165, 18), (162, 44), (170, 66), (160, 90), (172, 112), (166, 140), (250, 140), (250, 60),
                    (180, 18),
                ]), with: .color(ink.easternAfricaBush))
            for points in [
                [(154.0, 44.0), (157.0, 60.0), (148.0, 84.0), (138.0, 106.0), (142.0, 84.0), (150.0, 62.0)],
                [(140.0, 78.0), (138.0, 92.0), (122.0, 110.0), (128.0, 94.0)],
            ] {
                side.fill(.easternAfricaCurve(points), with: .color(ink.easternAfricaBush))
            }
        }

        static let bangas: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([(86, 126), (112, 112), (150, 108), (232, 104), (232, 128)]),
                with: .color(ink.easternAfricaStraw))
            baobab(context.easternAfricaPlaced(203, 114), ink)
            for (left, top, wall, stripe) in [
                (139.0, 95.0, ink.accent, ink.pale), (164.0, 91.0, ink.pale, ink.roof),
            ] {
                context.fill(.box(left, top, 20, 18), with: .color(wall))
                context.fill(.box(left, top + 12, 20, 3), with: .color(stripe))
                context.fill(.box(left + 3, top + 4, 5, 5), with: .color(ink.deep))
                context.fill(.box(left + 11.6, top + 4, 5.4, 14), with: .color(ink.deep))
                context.fill(
                    .polygon([(left - 3, top + 1), (left - 1, top - 6), (left + 23, top - 3), (left + 23, top + 1)]),
                    with: .color(ink.ridge))
            }
            context.palm(134, base: 114, height: 36, lean: -5, ink)
        }

        private static func baobab(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            for (tip, height) in [(-15.0, -44.0), (-6.0, -52.0), (6.0, -52.0), (15.0, -43.0)] {
                context.easternAfricaLine([(tip * 0.3, -26), (tip * 0.7, -36), (tip, height)], 2.6, ink.stone)
                context.disc(CGPoint(x: tip, y: height), 6.4, ink.leaf)
            }
            context.easternAfricaShade(
                .easternAfricaCurve([
                    (-11, 1), (-9, -10), (-8.6, -22), (-5, -30), (5, -30), (8.6, -22), (9, -10), (11, 1),
                ]),
                ink.pale, from: 1, ink.stone)
        }

        static let reef: NativeCountryDrawing = { context, ink in
            context.water(top: 110, from: 26, ink)
            context.fill(.box(120, 113, 100, 1.4), with: .color(ink.pale))
            context.ground(ink)
        }

        static func whale(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let whale = context.easternAfricaPlaced(56 + 34 * travel, 124 + 1.4 * sin(travel * 14))
            let puff = 1.05 + 0.2 * sin(travel * 20 + 1)
            whale.fill(
                .easternAfricaCurve([
                    (33.6, -12), (32.6, -20 * puff), (27, -26 * puff), (24, -23 * puff), (26, -30 * puff),
                    (32, -31 * puff),
                    (35, -26 * puff), (38, -31 * puff), (44, -30 * puff), (46, -23 * puff), (43, -26 * puff),
                    (37.4, -20 * puff), (36.4, -12),
                ]), with: .color(ink.haze))
            whale.fill(
                .easternAfricaCurve([
                    (-4, -11), (-8, -15), (-15, -18.6), (-18, -16), (-12, -12), (-15, -8), (-10, -7.4), (-5, -8),
                ]), with: .color(ink.deep))
            whale.fill(
                .easternAfricaCurve([
                    (-7, -12), (-2, -9), (6, -5), (14, -9), (24, -13), (35, -14), (45, -11), (52, -5), (50, 0.4),
                    (40, 3),
                    (22, 3), (8, 2), (-2, -4),
                ]), with: .color(ink.deep))
            whale.fill(.polygon([(13, -8), (17, -13.6), (20, -11)]), with: .color(ink.deep))
            whale.fill(
                .easternAfricaCurve([(51.6, -4), (50, 0.6), (40, 3.2), (28, 3), (33, -1), (42, -3)]),
                with: .color(ink.pale))
            for level in [-0.4, 1.4] { whale.fill(.box(33, level, 15, 0.8), with: .color(ink.slope)) }
            whale.fill(.easternAfricaCurve([(28, -2), (32, -1), (27, 4), (19, 6), (21, 2)]), with: .color(ink.stone))
            whale.disc(CGPoint(x: 41, y: -5.4), 0.9, ink.pale)
        }
    }
#endif
