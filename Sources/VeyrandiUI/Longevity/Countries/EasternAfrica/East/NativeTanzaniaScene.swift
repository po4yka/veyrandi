#if os(iOS)
    import SwiftUI

    enum NativeTanzaniaScene {
        static let kilimanjaro: NativeCountryDrawing = { context, ink in
            context.easternAfricaShade(
                .polygon([
                    (150, 132), (176, 88), (192, 74), (199, 66), (203, 57), (206, 60), (209, 51), (212, 55), (215, 53),
                    (218, 63), (226, 74), (226, 132),
                ]), ink.mid, from: 210, ink.ridge)
            let kibo = Path.easternAfricaCurve([
                (20, 140), (50, 116), (76, 92), (96, 68), (110, 49), (120, 40), (132, 36.6), (145, 38), (157, 36.4),
                (166, 42), (175, 56), (188, 76), (208, 96), (236, 116), (236, 144), (130, 148),
            ])
            context.fill(kibo, with: .color(ink.slope))
            var side = context
            side.clip(to: kibo)
            side.fill(
                .polygon([(157, 30), (154, 52), (164, 72), (158, 94), (172, 140), (240, 140), (240, 30)]),
                with: .color(ink.mid))
            for points in [
                [(124.0, 58.0), (128.0, 54.0), (122.0, 80.0), (106.0, 104.0), (112.0, 82.0)],
                [(140.0, 62.0), (145.0, 56.0), (144.0, 82.0), (134.0, 106.0), (134.0, 84.0)],
            ] {
                side.fill(.polygon(points), with: .color(ink.mid))
            }
            side.fill(
                .polygon([
                    (98, 30), (160, 30), (156, 44), (154, 60), (150, 50), (146, 48), (143, 62), (138, 54), (134, 52),
                    (130, 70), (126, 58), (121, 56), (114, 68), (113, 58), (102, 66),
                ]), with: .color(ink.pale))
            side.fill(
                .polygon([
                    (157, 30), (180, 30), (180, 62), (174, 56), (171, 66), (166, 52), (162, 60), (158, 48), (155, 56),
                ]),
                with: .color(ink.haze))
            for (left, base, width) in [
                (66.0, 97.0, 50.0), (104.0, 89.0, 60.0), (150.0, 96.0, 48.0), (186.0, 88.0, 46.0),
            ] {
                context.easternAfricaCloud(left, base, width: width, ink.haze)
            }
        }

        static let kopje: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([
                    (36, 138), (66, 116), (110, 105), (150, 102), (190, 98), (234, 98), (234, 138), (130, 142),
                ]),
                with: .color(ink.easternAfricaBush))
            for (center, base, width) in [(92.0, 109.0, 20.0), (134.0, 104.0, 16.0)] {
                context.fill(.box(center - 0.8, base - 10, 1.6, 11), with: .color(ink.deep))
                context.easternAfricaUmbrella(center, base - 13, width: width, ink)
            }
            context.fill(.polygon([(201.6, 106), (202.4, 84), (205.6, 84), (206.6, 106)]), with: .color(ink.deep))
            for (lean, rise) in [
                (-13.0, 20.0), (13.0, 20.0), (-9.0, 27.0), (9.0, 27.0), (-4.6, 31.0), (4.6, 31.0), (0.0, 33.0),
            ] {
                let color = lean < 0 ? ink.leaf : ink.easternAfricaBush
                context.easternAfricaLine(
                    [(204, 86), (204 + lean * 0.8, 83 - abs(lean) * 0.3), (204 + lean, 86 - rise)], 2.8, color)
            }
            for (left, top, width) in [(148.0, 106.0, 30.0), (194.0, 100.0, 36.0), (164.0, 95.0, 42.0)] {
                context.easternAfricaShade(
                    .easternAfricaCurve([
                        (left, 124), (left + 1, top + 8), (left + width * 0.2, top + 1), (left + width * 0.6, top),
                        (left + width * 0.95, top + 5), (left + width, 124),
                    ]), ink.pale, from: left + width * 0.6, ink.stone)
                context.easternAfricaLine(
                    [(left + width * 0.3, top + 5), (left + width * 0.36, top + 11), (left + width * 0.28, top + 17)],
                    0.9,
                    ink.slope)
            }
            lion(context.easternAfricaPlaced(172, 96), ink)
        }

        private static func lion(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let coat = ink.easternAfricaStraw
            context.easternAfricaLine([(24, -2.4), (30, -1), (33, 3)], 1.1, ink.roof)
            context.disc(CGPoint(x: 33.2, y: 3.6), 1.2, ink.deep)
            context.fill(
                .easternAfricaCurve([
                    (2, 0), (3, -5), (8, -8), (16, -7), (22, -8.4), (26.4, -4), (25.6, 0.6), (14, 1), (-4, 1.2),
                    (-5, -0.6),
                ]), with: .color(coat))
            context.fill(
                .easternAfricaCurve([(18, 0.8), (18.6, -4), (22, -5.4), (25, -2), (24, 1)]),
                with: .color(ink.easternAfricaClay))
            context.fill(
                .easternAfricaCurve([(-1, -8), (1.4, -13), (6, -13.8), (10, -10), (10, -4), (6, -0.6), (1.6, -2)]),
                with: .color(ink.roof))
            context.disc(CGPoint(x: 6.6, y: -12.4), 1.2, coat)
            context.fill(
                .easternAfricaCurve([(-2.8, -6.4), (-1.4, -10.4), (2.6, -11.6), (5.4, -8.6), (3.8, -4.8), (-0.8, -4)]),
                with: .color(coat))
            context.fill(.polygon([(-3.2, -7), (-1.4, -7.4), (-1.8, -5.8)]), with: .color(ink.deep))
            context.disc(CGPoint(x: 0.6, y: -8.4), 0.8, ink.deep)
        }

        static let grass: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([(30, 140), (62, 125), (116, 118), (170, 119), (234, 116), (234, 140), (120, 144)]),
                with: .color(ink.easternAfricaStraw))
            context.fill(
                .easternAfricaCurve([(96, 136), (130, 126.4), (180, 126), (234, 123), (234, 138)]),
                with: .color(ink.accent.mix(with: ink.pale, by: 0.25)))
            for (center, base, height) in [
                (64.0, 128.0, 6.0), (146.0, 124.0, 7.0), (188.0, 128.0, 9.0), (208.0, 125.0, 8.0),
            ] {
                context.easternAfricaGrass(center, base: base, height: height, ink.roof)
            }
            context.ground(ink)
        }

        static func herd(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, start) in [(16.0, 128.0), (53.0, 128.6), (92.0, 129.2)].enumerated() {
                let size = 0.82 + Double(index) * 0.09
                wildebeest(
                    context.easternAfricaPlaced(start.0 + 28 * travel, start.1, scale: size), ink,
                    28 * travel / size + Double(index) * 4.6)
            }
        }

        private static func wildebeest(_ context: GraphicsContext, _ ink: NativeCountryInk, _ distance: Double) {
            let coat = ink.ridge, far = ink.ridge.mix(with: ink.deep, by: 0.5)
            let walk = NativeEasternAfricaWalk(
                hind: CGPoint(x: 4.6, y: -13), fore: CGPoint(x: 21, y: -14), width: 4.4, ankle: 1.6, reach: 4.8,
                lift: 2.6,
                hock: 1.5, toe: 0.9)
            context.easternAfricaPair(walk, distance, near: false, far, ink.deep)
            context.fill(
                .easternAfricaCurve([(1.4, -17), (-1.8, -14), (-3.4, -6), (-1.4, -7.4), (0.6, -13)]),
                with: .color(ink.deep))
            context.fill(
                .easternAfricaCurve([
                    (0.6, -14.6), (3, -18.8), (10, -21), (17, -25.4), (22, -26), (27, -24.8), (30.4, -21.4),
                    (34, -13.6),
                    (32.6, -10.8), (29.4, -11.6), (27, -15.4), (24.4, -13), (21.4, -10.8), (12, -9.8), (4, -10.8),
                ]), with: .color(coat))
            context.easternAfricaPair(walk, distance, near: true, coat, ink.deep)
            context.fill(
                .easternAfricaCurve([(14.6, -24), (20, -28), (26.6, -26.4), (24, -22), (19.4, -17.4), (18.4, -21.6)]),
                with: .color(ink.deep))
            context.fill(
                .polygon([(22.4, -15.6), (27.6, -16.4), (30, -11.6), (27, -7.4), (24.6, -10.4)]), with: .color(ink.deep)
            )
            context.fill(
                .polygon([(28.4, -23), (30.6, -21.4), (34.2, -13.4), (32.6, -10.8), (30, -14)]), with: .color(ink.deep))
            var stripes = Path()
            for left in [9.0, 12.4, 15.8] {
                stripes.addPath(.polygon([(left, -20.4), (left + 1.1, -20.8), (left + 0.4, -13), (left - 0.6, -13)]))
            }
            context.fill(stripes, with: .color(ink.deep))
            context.fill(
                .polygon([
                    (26, -25.6), (29, -27.4), (33, -27.2), (34.6, -31.4), (35.4, -27), (33.6, -24.8), (28, -24.2),
                ]), with: .color(ink.deep))
            context.fill(
                .polygon([(26, -26.6), (23, -28.4), (22.8, -32), (21.2, -28), (24, -25)]), with: .color(ink.deep))
            context.disc(CGPoint(x: 29.4, y: -20), 0.8, ink.pale)
        }
    }
#endif
