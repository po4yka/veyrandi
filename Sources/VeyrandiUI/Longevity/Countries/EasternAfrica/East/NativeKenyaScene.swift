#if os(iOS)
    import SwiftUI

    enum NativeKenyaScene {
        static let mountain: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([
                    (56, 134), (84, 112), (110, 95), (132, 80), (150, 66), (180, 58), (204, 72), (236, 86), (236, 136),
                ]), with: .color(ink.slope))
            context.fill(
                .easternAfricaCurve([(172, 62), (190, 64), (208, 74), (236, 86), (236, 136), (166, 136), (180, 100)]),
                with: .color(ink.mid))
            for points in [
                [(140.0, 78.0), (146.0, 72.0), (142.0, 90.0), (128.0, 108.0), (134.0, 90.0)],
                [(120.0, 90.0), (126.0, 86.0), (118.0, 100.0), (104.0, 112.0), (112.0, 100.0)],
            ] {
                context.fill(.polygon(points), with: .color(ink.mid))
            }
            peaks(context, ink)
        }

        private static func peaks(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let massif = Path.polygon([
                (140, 82), (146, 68), (149, 58), (151, 60), (154, 47), (156.4, 50), (159, 34), (161, 36), (163.6, 23),
                (166, 28), (167.4, 32), (170, 26), (172, 31), (174, 42), (176, 40), (179, 52), (182, 46), (184.6, 56),
                (188, 60), (194, 72), (182, 84), (160, 88),
            ])
            context.fill(massif, with: .color(ink.mid))
            var rock = context
            rock.clip(to: massif)
            for points in [
                [
                    (163.6, 20.0), (167.0, 36.0), (163.0, 50.0), (170.0, 66.0), (166.0, 90.0), (200.0, 90.0),
                    (200.0, 40.0),
                ],
                [(154.0, 44.0), (157.0, 56.0), (153.0, 70.0), (158.0, 84.0), (148.0, 80.0), (152.0, 62.0)],
            ] {
                rock.fill(.polygon(points), with: .color(ink.ridge))
            }
            for points in [
                [
                    (158.0, 44.0), (160.6, 40.0), (160.0, 52.0), (163.0, 60.0), (156.0, 66.0), (150.0, 72.0),
                    (155.0, 58.0),
                ],
                [(166.4, 30.0), (168.6, 31.0), (168.0, 44.0), (172.0, 56.0), (168.0, 62.0), (165.0, 48.0)],
                [(174.0, 46.0), (176.4, 48.0), (178.0, 60.0), (184.0, 68.0), (176.0, 68.0), (173.0, 58.0)],
                [
                    (144.0, 78.0), (154.0, 70.0), (164.0, 74.0), (176.0, 70.0), (188.0, 76.0), (176.0, 78.0),
                    (164.0, 82.0), (154.0, 77.0),
                ],
            ] {
                rock.fill(.polygon(points), with: .color(ink.haze))
            }
        }

        static let acacia: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([(36, 138), (66, 120), (104, 110), (150, 106), (190, 102), (236, 104), (236, 138)]),
                with: .color(savanna(ink)))
            for (center, base) in [(88.0, 114.0), (150.0, 107.0)] {
                context.fill(.box(center - 0.7, base - 9, 1.4, 10), with: .color(ink.deep))
                context.easternAfricaUmbrella(center, base - 12, width: 17, ink)
            }
            context.fill(
                .polygon([(192, 126), (194, 110), (193, 101), (197, 101), (198, 110), (201, 126)]),
                with: .color(ink.deep))
            for (points, width) in [
                ([(194.6, 104.0), (186.0, 92.0), (180.0, 80.0)], 2.4),
                ([(195.0, 104.0), (197.0, 90.0), (194.0, 72.0)], 2.4),
                ([(196.0, 104.0), (206.0, 92.0), (212.0, 78.0)], 2.4), ([(187.0, 93.0), (190.0, 80.0)], 1.4),
            ] {
                context.easternAfricaLine(points, width, ink.deep)
            }
            context.easternAfricaUmbrella(186, 77, width: 38, ink)
            context.easternAfricaUmbrella(211, 74, width: 34, ink)
            context.easternAfricaUmbrella(198, 67, width: 40, ink)
        }

        private static func savanna(_ ink: NativeCountryInk) -> Color {
            ink.leaf.mix(with: ink.easternAfricaStraw, by: 0.42)
        }

        static let plain: NativeCountryDrawing = { context, ink in
            giraffe(context.easternAfricaPlaced(97, 122, scale: 0.42), ink, distance: 4)
            context.fill(
                .easternAfricaCurve([
                    (30, 140), (58, 126), (104, 121), (150, 123), (196, 120), (236, 121), (236, 140), (130, 144),
                ]),
                with: .color(ink.easternAfricaClay))
            giraffe(context.easternAfricaPlaced(126, 128.6, scale: 0.98), ink, distance: 9)
            for (center, height) in [(72.0, 7.0), (114.0, 8.0), (184.0, 9.0), (208.0, 8.0)] {
                context.easternAfricaGrass(center, base: 129, height: height, ink.leaf)
            }
            context.ground(ink)
        }

        private static func giraffe(_ context: GraphicsContext, _ ink: NativeCountryInk, distance: Double) {
            let coat = ink.easternAfricaStraw, patch = ink.roof.mix(with: ink.deep, by: 0.12)
            let walk = NativeEasternAfricaWalk(
                hind: CGPoint(x: 5.4, y: -28), fore: CGPoint(x: 19, y: -30), width: 5, ankle: 1.9, reach: 5, lift: 2.4,
                hock: 1.4, toe: 1)
            context.easternAfricaPair(
                walk, distance, near: false, ink.easternAfricaClay.mix(with: ink.roof, by: 0.3), ink.deep)
            context.easternAfricaLine([(1.4, -32), (-0.8, -25), (-0.4, -20)], 1, patch)
            context.fill(.polygon([(-1.2, -20.4), (0.4, -20.4), (0.6, -14.6), (-1.4, -15)]), with: .color(ink.deep))
            let body = Path.easternAfricaCurve([
                (1, -28), (2.6, -34), (8, -37.6), (14, -41.4), (18, -45), (21.6, -54), (25, -64), (27.4, -71),
                (30.4, -73.4),
                (33.6, -71.6), (40, -66), (39.4, -63.6), (34, -64.6), (31.2, -64), (29, -55), (26.4, -45), (24.6, -37),
                (22.6, -30), (18, -26), (10, -25.4), (3.4, -25.4),
            ])
            context.fill(body, with: .color(coat))
            context.easternAfricaPair(walk, distance, near: true, coat, ink.deep)
            var hide = context
            hide.clip(to: body)
            var patches = Path()
            for (left, top, size) in [
                (2.0, -33.6, 4.2), (6.8, -36.6, 4.6), (12.0, -39.6, 4.8), (3.0, -28.6, 3.6), (7.6, -31.0, 4.4),
                (12.8, -33.6, 4.6), (18.0, -36.6, 4.4), (17.6, -31.2, 4.2), (12.6, -28.2, 3.6), (17.4, -42.6, 4.0),
                (22.2, -41.6, 3.4), (19.6, -48.0, 3.6), (23.8, -46.8, 3.0), (21.8, -53.0, 3.2), (25.6, -52.2, 2.8),
                (23.8, -57.8, 3.0), (27.2, -57.2, 2.4), (25.4, -62.4, 2.6), (28.4, -62.0, 2.2),
            ] {
                patches.addPath(
                    .polygon([
                        (left, top + size * 0.24), (left + size * 0.5, top), (left + size, top + size * 0.34),
                        (left + size * 0.86, top + size * 0.88), (left + size * 0.3, top + size),
                    ]))
            }
            hide.fill(patches, with: .color(patch))
            hide.easternAfricaLine([(15, -44), (20.6, -56), (26.6, -72)], 1.6, patch)
            for (left, lean) in [(28.6, -0.8), (30.6, 0.2)] {
                context.easternAfricaLine([(left, -72), (left + lean, -76.4)], 1.1, coat)
                context.disc(CGPoint(x: left + lean, y: -76.6), 1, ink.deep)
            }
            context.fill(.polygon([(28, -71.6), (23.4, -72.4), (26.8, -69.4)]), with: .color(coat))
            context.disc(CGPoint(x: 32.6, y: -69.6), 0.95, ink.deep)
            context.easternAfricaLine([(36.6, -64.6), (39.2, -65)], 0.7, patch)
        }

        static func balloon(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var balloon = context.easternAfricaPlaced(66 + 30 * travel, 97 - 59 * travel)
            balloon.rotate(by: .degrees(2.4 * sin(travel * 9)))
            func envelope(_ share: Double) -> Path {
                .easternAfricaCurve(
                    [
                        (0.0, -19.0), (10.4, -15.6), (15.8, -5.6), (13.6, 5.0), (7.0, 13.6), (3.8, 17.4), (-3.8, 17.4),
                        (-7.0, 13.6), (-13.6, 5.0), (-15.8, -5.6), (-10.4, -15.6),
                    ].map { ($0.0 * share, $0.1) })
            }
            for (share, color) in [
                (1.0, ink.roof), (0.8, ink.accent), (0.56, ink.pale), (0.3, ink.accent),
            ] {
                balloon.fill(envelope(share), with: .color(color))
            }
            balloon.fill(.polygon([(-4.4, 16.4), (4.4, 16.4), (3.6, 19), (-3.6, 19)]), with: .color(ink.deep))
            for side in [-1.0, 1.0] {
                balloon.easternAfricaLine([(side * 3.4, 18.6), (side * 3, 25)], 0.8, ink.deep)
            }
            balloon.fill(
                .polygon([(-1, 23), (1, 23), (0.2, 19.6 - 1.4 * abs(sin(travel * 26)))]), with: .color(ink.accent))
            balloon.fill(
                .polygon([(-3.8, 24.6), (3.8, 24.6), (3.2, 30), (-3.2, 30)]), with: .color(ink.easternAfricaClay))
            balloon.fill(.box(-4.2, 24, 8.4, 1.4), with: .color(ink.deep))
            balloon.fill(.box(-3.5, 27, 7, 0.9), with: .color(ink.roof))
        }
    }
#endif
