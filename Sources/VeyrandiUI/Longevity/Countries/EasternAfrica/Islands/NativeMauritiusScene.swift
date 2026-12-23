#if os(iOS)
    import SwiftUI

    enum NativeMauritiusScene {
        static let morne: NativeCountryDrawing = { context, ink in
            context.easternAfricaCloud(62, 50, width: 36, ink.haze)
            context.fill(
                .polygon([
                    (54, 124), (82, 111), (100, 101), (106, 86), (109, 68), (115, 53), (123, 44), (134, 40), (146, 42),
                    (156, 35), (168, 33), (180, 36), (187, 46), (190, 62), (194, 78), (204, 92), (220, 100), (220, 124),
                ]), with: .color(ink.slope))
            for points in [
                [(134.0, 40.0), (146.0, 42.0), (143.0, 60.0), (148.0, 84.0), (139.0, 100.0), (133.0, 70.0)],
                [(156.0, 35.0), (168.0, 33.0), (166.0, 56.0), (171.0, 84.0), (160.0, 98.0), (155.0, 60.0)],
                [(115.0, 53.0), (120.0, 47.0), (118.0, 66.0), (122.0, 88.0), (114.0, 98.0), (112.0, 72.0)],
            ] {
                context.fill(.polygon(points), with: .color(ink.mid))
            }
            context.fill(
                .polygon([
                    (168, 33), (180, 36), (187, 46), (190, 62), (194, 78), (204, 92), (220, 100), (220, 124),
                    (176, 124),
                    (180, 92), (174, 66), (177, 48),
                ]), with: .color(ink.ridge))
            for points in [
                [(123.0, 44.0), (134.0, 40.0), (146.0, 42.0), (145.0, 46.0), (134.0, 44.6), (124.0, 49.0)],
                [(156.0, 35.0), (168.0, 33.0), (180.0, 36.0), (182.0, 40.0), (168.0, 37.0), (156.0, 39.6)],
                [(122.0, 70.0), (131.0, 66.0), (131.0, 69.6), (123.0, 74.0)],
                [(149.0, 66.0), (154.0, 63.0), (155.0, 67.0), (150.0, 70.0)],
                [(180.0, 60.0), (188.0, 57.0), (189.0, 60.6), (181.0, 64.0)],
            ] {
                context.fill(.polygon(points), with: .color(ink.easternAfricaBush))
            }
            context.fill(
                .easternAfricaCurve([
                    (44, 128), (80, 113), (100, 101), (118, 95), (134, 99), (150, 92), (168, 96), (186, 88), (206, 97),
                    (234, 101), (234, 128), (140, 134),
                ]), with: .color(ink.easternAfricaBush))
        }

        static let estate: NativeCountryDrawing = { context, ink in
            context.easternAfricaCrown([(176, 95, 6), (186, 91, 8), (198, 93, 7), (210, 96, 7)], ink)
            context.easternAfricaShade(.box(166, 99, 40, 20), ink.pale, from: 190, ink.stone)
            context.fill(.polygon([(163, 100), (171, 90), (201, 90), (209, 100)]), with: .color(ink.roof))
            for left in [171.6, 180.6] {
                context.fill(.easternAfricaArch(left, 104, 6, 15), with: .color(ink.ridge))
            }
            context.easternAfricaShade(
                .polygon([(148, 118), (151.6, 60), (160.4, 60), (164, 118)]),
                ink.ridge.mix(with: ink.roof, by: 0.3), from: 157, ink.deep)
            for level in 0..<9 {
                let top = 66 + Double(level) * 5.6, slide = Double(level % 2) * 1.6
                context.fill(.box(152.4 + slide, top, 3, 1.2), with: .color(ink.slope))
                context.fill(.box(157.6 + slide * 0.6, top + 2.6, 2.4, 1.2), with: .color(ink.mid))
            }
            context.fill(.box(150, 57, 12, 3.4), with: .color(ink.slope))
            context.fill(.box(151.4, 54.6, 9.2, 2.6), with: .color(ink.deep))
            context.fill(.polygon([(146, 118), (147, 110), (165, 110), (166, 118)]), with: .color(ink.slope))
            context.palm(137, base: 118, height: 44, lean: -4, ink)
            for cane in 0..<12 {
                let root = 88 + Double(cane) * 3.8, top = 101 + Double(cane * 5 % 4) * 1.4
                context.fill(
                    .polygon([(root - 1.4, 118), (root + 1.4, 118), (root + Double(cane % 3) * 2 - 2, top)]),
                    with: .color(ink.leaf))
                guard cane.isMultiple(of: 2) else { continue }
                context.fill(
                    .polygon([
                        (root - 1.2, top + 4), (root + 0.4, top + 4), (root + 0.6, top - 5), (root - 0.6, top - 1),
                    ]),
                    with: .color(ink.easternAfricaStraw))
            }
            context.fill(
                .easternAfricaCurve([
                    (52, 124), (78, 117.6), (130, 116), (190, 115), (234, 114), (234, 126), (140, 128),
                ]),
                with: .color(ink.easternAfricaStraw))
        }

        static let lagoon: NativeCountryDrawing = { context, ink in
            context.water(top: 118.6, from: 28, ink)
            context.fill(.box(98, 119.4, 60, 1), with: .color(ink.haze))
            context.fill(
                .easternAfricaCurve([(158, 140), (172, 124), (194, 118), (234, 116), (234, 140)]),
                with: .color(ink.easternAfricaStraw))
            context.easternAfricaGrass(213, base: 128, height: 13, ink.leaf)
            dodo(context.easternAfricaPlaced(195, 128, scale: -1.12), ink)
            context.ground(ink)
        }

        private static func dodo(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            for (left, tone) in [(3.6, ink.roof), (-1.4, ink.accent)] {
                context.fill(.box(left, -7.4, 2.2, 7), with: .color(tone))
                context.fill(
                    .polygon([(left - 1.4, 0.2), (left, -1.6), (left + 2.2, -1.6), (left + 5, 0.2)]), with: .color(tone)
                )
            }
            for (left, top) in [(-10.4, -16.4), (-12.0, -13.4), (-8.6, -18.4)] {
                context.disc(CGPoint(x: left, y: top), 2.2, ink.pale)
            }
            context.fill(
                .easternAfricaCurve([
                    (-10, -9), (-9.4, -13), (-5, -15.8), (0, -17), (4, -20), (5, -25), (7.4, -28.6), (11.6, -28.8),
                    (14, -25.6), (13, -21.6), (12.6, -16), (10, -9), (4, -5.4), (-4, -5.6),
                ]), with: .color(ink.ridge))
            context.fill(
                .easternAfricaCurve([(7, -8), (11.6, -14), (12, -18), (8.6, -15), (3, -7.4)]), with: .color(ink.mid))
            context.fill(
                .easternAfricaCurve([(-7, -12.4), (-1.6, -15), (3.4, -13), (0.4, -9.4), (-4.6, -9)]),
                with: .color(ink.stone))
            context.easternAfricaLine([(-5, -11), (0, -12)], 0.8, ink.mid)
            context.fill(
                .easternAfricaCurve([(10.8, -28.4), (15, -27.4), (15.6, -24), (13, -22.2), (10.8, -24)]),
                with: .color(ink.stone))
            context.fill(
                .easternAfricaCurve([
                    (13.8, -27.2), (18, -26.6), (21.8, -25.4), (23.6, -21.4), (22.4, -19.8), (20, -21.8), (16.6, -22.2),
                    (13.6, -23),
                ]), with: .color(ink.easternAfricaStraw))
            context.fill(.polygon([(20.4, -26), (22.8, -24.4), (23.6, -19.6), (20.4, -22)]), with: .color(ink.accent))
            context.easternAfricaLine([(13.6, -24.2), (20.4, -23.4)], 0.8, ink.roof)
            context.disc(CGPoint(x: 11.4, y: -25.8), 1.3, ink.pale)
            context.disc(CGPoint(x: 11.6, y: -25.8), 0.7, ink.deep)
        }

        static func pirogue(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var boat = context.easternAfricaPlaced(40 + 64 * travel, 127 + 0.5 * sin(travel * 16))
            boat.rotate(by: .degrees(1.6 * sin(travel * 16 + 1)))
            let belly = 2 + 1.4 * sin(travel * 13)
            boat.easternAfricaLine([(15, -5), (15, -41)], 1.4, ink.deep)
            let main = Path {
                $0.move(to: CGPoint(x: 16, y: -41))
                $0.addQuadCurve(to: CGPoint(x: 40, y: -11), control: CGPoint(x: 32 + belly, y: -30))
                $0.addQuadCurve(to: CGPoint(x: 16, y: -9.6), control: CGPoint(x: 28, y: -8.4))
            }
            boat.fill(main, with: .color(ink.accent))
            var cloth = boat
            cloth.clip(to: main)
            cloth.fill(.polygon([(14, -26), (42, -28), (42, -21), (14, -18.4)]), with: .color(ink.pale))
            cloth.fill(.polygon([(14, -14), (42, -15.6), (42, -8), (14, -8)]), with: .color(ink.roof))
            for level in [-33.0, -22.4, -12.4] { cloth.fill(.box(14, level, 7, 0.8), with: .color(ink.deep)) }
            boat.fill(
                Path {
                    $0.move(to: CGPoint(x: 13.6, y: -36))
                    $0.addQuadCurve(to: CGPoint(x: -3, y: -8.4), control: CGPoint(x: 2 - belly, y: -22))
                    $0.addQuadCurve(to: CGPoint(x: 13.6, y: -10), control: CGPoint(x: 6, y: -7.6))
                }, with: .color(ink.easternAfricaStraw))
            boat.easternAfricaLine([(15, -8.4), (41, -10)], 1.1, ink.deep)
            boat.fill(
                .easternAfricaCurve([
                    (-7, -9), (4, -6.6), (22, -6), (40, -7.4), (46, -9.4), (40, -1), (30, 0.6), (6, 0.6), (-2, -2),
                ]),
                with: .color(ink.deep))
            boat.fill(
                .polygon([(-4.6, -7), (8, -5.2), (24, -4.6), (43.4, -7.2), (41, -4), (24, -1.8), (6, -2.2), (-2, -4)]),
                with: .color(ink.pale))
            boat.fill(
                .polygon([(-2, -4.2), (24, -2.6), (41, -4.4), (40, -3), (24, -1.4), (4, -2)]), with: .color(ink.accent))
            boat.fill(.polygon([(33, 0.8), (40, -2), (47, 0.8)]), with: .color(ink.haze))
            boat.fill(.box(-18, 0, 14, 1), with: .color(ink.haze))
        }
    }
#endif
