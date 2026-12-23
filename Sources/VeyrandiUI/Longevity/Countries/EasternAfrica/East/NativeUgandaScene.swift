#if os(iOS)
    import SwiftUI

    enum NativeUgandaScene {
        static let gorge: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([(112, 90), (112, 56), (130, 38), (160, 36), (196, 30), (232, 32), (232, 90)]),
                with: .color(ink.easternAfricaBush))
            context.easternAfricaCrown(
                [(126, 38, 6), (135, 34, 7), (144, 37, 5.6), (182, 31, 7), (192, 27, 8), (202, 30, 6.6)], ink)
            context.fill(
                .polygon([
                    (100, 122), (104, 76), (114, 60), (124, 50), (140, 47), (152, 45), (172, 45), (184, 42), (204, 44),
                    (212, 70), (214, 122),
                ]), with: .color(ink.easternAfricaStraw))
            for points in [
                [
                    (124.0, 50.0), (136.0, 48.0), (131.0, 62.0), (137.0, 76.0), (128.0, 96.0), (132.0, 122.0),
                    (112.0, 122.0), (118.0, 86.0),
                ],
                [
                    (148.0, 46.0), (157.0, 45.0), (153.0, 60.0), (158.0, 72.0), (150.0, 88.0), (146.0, 112.0),
                    (140.0, 112.0), (147.0, 80.0), (143.0, 62.0),
                ],
                [
                    (172.0, 45.0), (184.0, 42.0), (192.0, 60.0), (186.0, 78.0), (194.0, 98.0), (190.0, 120.0),
                    (178.0, 116.0), (176.0, 90.0), (170.0, 72.0), (174.0, 58.0),
                ],
            ] {
                context.fill(.polygon(points), with: .color(ink.easternAfricaClay))
            }
            for points in [
                [
                    (151.0, 45.0), (157.0, 45.0), (155.0, 58.0), (160.0, 71.0), (154.0, 86.0), (148.0, 100.0),
                    (151.0, 80.0), (147.0, 66.0),
                ],
                [
                    (168.0, 45.0), (174.0, 45.0), (176.0, 60.0), (172.0, 72.0), (180.0, 92.0), (176.0, 104.0),
                    (170.0, 84.0), (165.0, 66.0),
                ],
            ] {
                context.fill(.polygon(points), with: .color(ink.roof))
            }
        }

        static let falls: NativeCountryDrawing = { context, ink in
            context.fill(.polygon([(142, 41), (182, 41), (168, 46), (157, 46)]), with: .color(ink.haze))
            context.fill(
                .polygon([
                    (157, 45), (168, 45), (166, 58), (169, 70), (174, 84), (184, 100), (190, 122), (134, 122),
                    (144, 100),
                    (156, 84), (160, 71), (156, 58),
                ]), with: .color(ink.haze))
            for points in [
                [
                    (161.0, 47.0), (163.0, 47.0), (161.0, 60.0), (165.0, 74.0), (160.0, 92.0), (150.0, 110.0),
                    (157.0, 88.0), (161.0, 73.0), (158.8, 59.0),
                ],
                [
                    (165.0, 48.0), (164.0, 60.0), (168.0, 74.0), (176.0, 96.0), (178.0, 112.0), (171.0, 94.0),
                    (166.0, 76.0), (162.8, 60.0),
                ],
            ] {
                context.fill(.polygon(points), with: .color(ink.slope))
            }
            context.fill(
                .easternAfricaCurve([
                    (34, 136), (56, 114), (76, 92), (94, 68), (108, 56), (120, 62), (124, 76), (122, 96), (132, 112),
                    (140, 126), (90, 138),
                ]), with: .color(ink.leaf))
            context.fill(
                .easternAfricaCurve([
                    (186, 126), (194, 110), (190, 92), (196, 72), (204, 54), (218, 46), (236, 44), (236, 136),
                ]), with: .color(ink.leaf))
            slopes(context, ink)
            for (left, top, width) in [(132.0, 121.0, 26.0), (150.0, 118.0, 30.0), (166.0, 122.0, 28.0)] {
                context.easternAfricaCloud(left, top, width: width, ink.haze)
            }
        }

        private static func slopes(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            for (left, base, height) in [(119.0, 58.0, 12.0), (101.0, 72.0, 13.0), (212.0, 58.0, 16.0)] {
                context.fill(.box(left - 0.8, base - height, 1.6, height + 4), with: .color(ink.deep))
                context.easternAfricaUmbrella(left, base - height - 4, width: 19, ink)
            }
            context.easternAfricaCrown([(66, 111, 5), (74, 106, 6.4), (83, 109, 5)], ink)
            context.easternAfricaCrown([(94, 98, 5), (102, 93, 6.4), (111, 97, 5)], ink)
            context.easternAfricaCrown([(112, 117, 4.4), (119, 113, 5.4), (126, 118, 4)], ink)
            context.easternAfricaCrown([(201, 88, 5), (209, 83, 6.6), (218, 88, 6)], ink)
            context.easternAfricaCrown([(200, 114, 5), (208, 109, 6.4), (217, 113, 5.4)], ink)
        }

        static let river: NativeCountryDrawing = { context, ink in
            context.water(top: 118, from: 34, ink)
            for (left, top, width) in [(132.0, 118.6, 20.0), (158.0, 120.4, 24.0), (190.0, 119.0, 14.0)] {
                context.easternAfricaMist(left, top, width: width, ink.haze)
            }
            hippo(context.easternAfricaPlaced(98, 129, scale: 1.02), ink)
            hippo(context.easternAfricaPlaced(176, 127.6, scale: -0.8), ink)
            context.easternAfricaPapyrus(209, base: 130, height: 29, ink)
            context.ground(ink)
        }

        private static func hippo(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let hide = ink.roof.mix(with: ink.deep, by: 0.5), blush = ink.roof.mix(with: ink.pale, by: 0.25)
            context.fill(
                .easternAfricaCurve([(-30, 1), (-27, -5), (-20, -8), (-12, -7), (-6, -2.4), (-6, 1)]),
                with: .color(hide))
            context.fill(
                .easternAfricaCurve([(-26, -4.4), (-20, -7), (-13, -6.2), (-18, -4.6)]),
                with: .color(ink.roof))
            context.fill(
                .easternAfricaCurve([
                    (-6, 1), (-5, -6), (-1.6, -10.6), (3, -11.4), (7, -9), (11, -7), (15.6, -8.4), (19.6, -6.4),
                    (20.4, -1.6), (19, 1), (6, 1.6),
                ]), with: .color(hide))
            context.fill(
                .easternAfricaCurve([(4, 1), (8, -3), (14, -3.6), (19.6, -2.6), (19, 1), (12, 1.4)]),
                with: .color(blush))
            context.fill(
                .easternAfricaCurve([(-3.4, -9.4), (-4.6, -13), (-2.4, -14.4), (-0.2, -12.4), (-0.6, -9.8)]),
                with: .color(blush))
            context.fill(
                .easternAfricaCurve([(4, -10.4), (5.2, -13), (7.8, -12.6), (8.4, -9.4)]), with: .color(hide))
            context.disc(CGPoint(x: 6.4, y: -10.8), 0.9, ink.pale)
            context.fill(Path(ellipseIn: CGRect(x: 15.6, y: -8.6, width: 2.6, height: 1.6)), with: .color(ink.deep))
            context.fill(.box(-34, 0.2, 58, 1.1), with: .color(ink.haze))
        }

        static func crane(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let bird = context.easternAfricaPlaced(66 + 18 * travel, 112 - 74 * sin(travel * .pi / 2), scale: 0.98)
            let beat = 0.3 + 0.7 * cos(travel * 31.4)
            func wing(_ shift: Double, _ points: [(Double, Double)], _ color: Color) {
                bird.fill(.polygon(points.map { ($0.0 + shift, -1.6 + $0.1 * beat) }), with: .color(color))
            }
            let whole = [
                (6.0, 0.0), (9.6, -7.0), (9.0, -15.0), (4.6, -22.6), (0.6, -27.0), (0.4, -22.6), (-3.6, -25.0),
                (-3.0, -20.4), (-7.0, -21.6), (-5.8, -16.6), (-9.6, -16.0), (-8.0, -11.0), (-9.4, -6.0), (-7.0, 0.0),
            ]
            wing(3, whole, ink.ridge)
            bird.easternAfricaLine([(-8, 0), (-27, 3.4)], 1.1, ink.deep)
            bird.easternAfricaLine([(-8, 1), (-26, 5.4)], 1.1, ink.deep)
            bird.fill(
                .easternAfricaCurve([
                    (-14, 1.8), (-7, -2), (0, -3.4), (7, -3.4), (14, -4.2), (20, -5.6), (26, -7), (26.6, -5.2),
                    (20, -3.4), (14, -1.6),
                    (8, 0.8), (1, 3), (-6, 3),
                ]), with: .color(ink.slope))
            wing(0, whole, ink.deep)
            wing(0, [(-7, 0), (-9.4, -6), (-8, -11), (-3.4, -12.4), (0.6, -8), (1, 0)], ink.roof)
            wing(0, [(6, 0), (9.6, -7), (9.2, -14), (5.6, -15.4), (0.6, -8), (0, 0)], ink.haze)
            var crest = Path()
            for ray in 0..<7 {
                let angle = Double.pi * (0.94 + Double(ray) * 0.1)
                crest.addPath(
                    .polygon([
                        (25.4, -5.4), (26.6, -7.4), (26.2 + cos(angle + 0.08) * 6.4, -6.8 + sin(angle + 0.08) * 6.4),
                        (26.2 + cos(angle - 0.08) * 6.4, -6.8 + sin(angle - 0.08) * 6.4),
                    ]))
            }
            bird.fill(crest, with: .color(ink.accent))
            bird.disc(CGPoint(x: 27, y: -6.4), 2.1, ink.deep)
            bird.disc(CGPoint(x: 26.8, y: -5.9), 1.1, ink.haze)
            bird.disc(CGPoint(x: 27.2, y: -3.9), 0.8, ink.roof)
            bird.fill(.polygon([(28.4, -7.4), (32.4, -5.4), (28.4, -5.2)]), with: .color(ink.deep))
        }
    }
#endif
