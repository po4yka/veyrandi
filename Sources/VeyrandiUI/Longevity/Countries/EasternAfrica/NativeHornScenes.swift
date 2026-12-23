#if os(iOS)
    import SwiftUI

    enum NativeDjiboutiScene {
        static let steam: NativeCountryDrawing = { context, ink in
            for (left, top, radius) in [
                (164.0, 32.0, 3.4), (169.0, 26.0, 4.6), (176.0, 20.0, 6.0), (204.0, 52.0, 3.0), (208.0, 46.0, 4.2),
                (125.0, 58.0, 2.8), (128.0, 52.0, 3.8),
            ] {
                context.disc(CGPoint(x: left, y: top), radius, ink.haze)
            }
            context.fill(
                .polygon([(56, 122), (74, 112), (96, 111), (104, 106), (220, 102), (220, 124), (56, 124)]),
                with: .color(ink.slope))
        }

        static let chimneys: NativeCountryDrawing = { context, ink in
            spire(
                context, ink,
                [
                    (184, 124), (190, 98), (195, 90), (196, 76), (201, 66), (203, 54), (207, 62), (212, 74), (213, 90),
                    (220, 100), (224, 124),
                ], ridge: [(203, 54), (201, 74), (207, 92), (203, 124)])
            spire(
                context, ink,
                [
                    (106, 124), (111, 104), (116, 96), (117, 82), (122, 74), (124, 60), (128, 72), (132, 84), (134, 98),
                    (141, 108), (145, 124),
                ], ridge: [(124, 60), (122, 82), (128, 100), (124, 124)])
            spire(
                context, ink,
                [
                    (138, 124), (145, 96), (150, 88), (151, 68), (157, 60), (158, 46), (163, 34), (167, 48), (172, 54),
                    (174, 70), (180, 78), (182, 96), (190, 106), (194, 124),
                ], ridge: [(163, 34), (160, 56), (167, 74), (162, 96), (169, 124)])
            spire(
                context, ink, [(80, 124), (86, 110), (89, 102), (92, 92), (96, 102), (100, 110), (106, 124)],
                ridge: [(92, 92), (91, 108), (95, 124)])
        }

        private static func spire(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ outline: [(Double, Double)],
            ridge: [(Double, Double)]
        ) {
            context.fill(.polygon(outline), with: .color(ink.stone))
            var shaded = context
            shaded.clip(to: .polygon(outline))
            shaded.fill(.polygon(ridge + [(230, 124), (230, 30)]), with: .color(ink.mid))
            for level in [84.0, 98.0, 110.0] {
                shaded.fill(.box(ridge[0].0 - 26, level, 26, 1), with: .color(ink.slope))
                shaded.fill(.box(ridge[0].0 + 4, level + 5, 30, 1), with: .color(ink.ridge))
            }
        }

        static let saltLake: NativeCountryDrawing = { context, ink in
            context.fill(.polygon([(36, 132), (58, 119), (220, 116), (220, 132)]), with: .color(ink.pale))
            context.fill(.polygon([(70, 132), (92, 123), (220, 121), (220, 132)]), with: .color(ink.mid))
            for (left, top) in [(118.0, 125.0), (158.0, 123.6), (188.0, 126.0)] {
                context.fill(.box(left, top, 16, 0.9), with: .color(ink.pale))
            }
            for (left, size) in [(66.0, 1.0), (79.0, 0.84)] {
                wader(context.easternAfricaPlaced(left, 128, scale: size), ink)
            }
            context.ground(ink)
        }

        private static func wader(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.fill(.box(-1.6, -12, 1, 12), with: .color(ink.roof))
            context.fill(.box(1.4, -12, 1, 12), with: .color(ink.roof))
            context.fill(
                .easternAfricaCurve([(-7, -13), (-3, -17), (3, -17), (5, -14), (1, -11), (-4, -11)]),
                with: .color(ink.roof))
            context.easternAfricaLine([(4, -15), (7, -18), (5.4, -22), (7, -26)], 1.6, ink.roof)
            context.disc(CGPoint(x: 7.4, y: -26), 1.7, ink.roof)
            context.fill(.polygon([(8, -27), (11, -25), (9.8, -22.6), (8.4, -24.8)]), with: .color(ink.deep))
        }

        static func flamingos(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, start) in [(60.0, 92.0), (35.0, 84.0), (38.0, 102.0), (17.0, 93.0)].enumerated() {
                let bird = context.easternAfricaPlaced(
                    start.0 + 68 * travel, start.1 - 64 * sin(travel * .pi / 2), scale: 0.95 - Double(index) * 0.06)
                let lift = 7 + 5 * sin(travel * 30 + Double(index) * 1.3)
                bird.easternAfricaLine([(-4, 0), (-17, 1.8)], 1, ink.roof)
                bird.easternAfricaLine([(4, -0.4), (14, -2)], 1.5, ink.roof)
                bird.disc(CGPoint(x: 14.6, y: -2.2), 1.6, ink.roof)
                bird.fill(.polygon([(15, -3.4), (19, -1), (15.4, -0.8)]), with: .color(ink.deep))
                bird.fill(.polygon([(-4, -1), (4, -1), (-1, -lift - 3), (-9, -lift)]), with: .color(ink.deep))
                bird.fill(.polygon([(-4, -1), (4, -1), (0.4, -lift), (-6, -lift * 0.8)]), with: .color(ink.accent))
                bird.fill(Path(ellipseIn: CGRect(x: -6, y: -2.4, width: 12, height: 5)), with: .color(ink.roof))
            }
        }
    }

    enum NativeEritreaScene {
        static let cathedral: NativeCountryDrawing = { context, ink in
            context.palm(76, base: 129, height: 54, lean: -3, ink)
            context.fill(.box(166, 88, 54, 41), with: .color(ink.easternAfricaClay))
            context.fill(.polygon([(162, 90), (193, 70), (224, 90)]), with: .color(ink.roof))
            context.easternAfricaShade(
                .box(178, 38, 19, 91), ink.roof, from: 189, ink.roof.mix(with: ink.deep, by: 0.3))
            for level in [38.0, 58.0, 76.0] { context.fill(.box(176.6, level, 21.8, 2), with: .color(ink.pale)) }
            context.arches(CGRect(x: 179, y: 43, width: 17, height: 13), count: 2, ink.deep)
            context.arches(CGRect(x: 179, y: 63, width: 17, height: 11), count: 2, ink.deep)
            context.easternAfricaShade(
                .polygon([(177, 38), (187.5, 14), (198, 38)]), ink.easternAfricaClay, from: 187.5, ink.roof)
        }

        static let garage: NativeCountryDrawing = { context, ink in
            context.easternAfricaShade(.box(107, 104, 42, 25), ink.pale, from: 134, ink.stone)
            context.windows(CGRect(x: 109, y: 109, width: 38, height: 16), columns: 6, rows: 1, ink.deep)
            context.fill(
                .polygon([
                    (54, 100), (110, 95), (146, 95), (202, 100), (202, 102.4), (146, 107), (110, 107), (54, 102.4),
                ]),
                with: .color(ink.stone))
            context.fill(
                .polygon([(54, 100), (110, 95), (146, 95), (202, 100), (202, 101.2), (54, 101.2)]),
                with: .color(ink.pale))
            context.fill(.polygon([(54, 100.6), (108, 98.8), (108, 101), (54, 101.8)]), with: .color(ink.accent))
            context.fill(.polygon([(202, 100.6), (148, 98.8), (148, 101), (202, 101.8)]), with: .color(ink.accent))
            context.easternAfricaShade(.box(109, 86, 38, 14), ink.pale, from: 134, ink.stone)
            context.fill(.box(109, 89, 38, 4.4), with: .color(ink.deep))
            context.easternAfricaShade(.box(114, 66, 28, 20), ink.pale, from: 133, ink.stone)
            for level in [69.0, 75.5] { context.fill(.box(114, level, 28, 4), with: .color(ink.deep)) }
            context.easternAfricaShade(.box(117, 60, 22, 6), ink.pale, from: 133, ink.stone)
            context.fill(.box(116, 59, 24, 1.8), with: .color(ink.accent))
            for mullion in 0..<6 {
                context.fill(.box(117 + Double(mullion) * 4.4, 69, 1, 10.5), with: .color(ink.pale))
            }
        }

        static let avenue: NativeCountryDrawing = { context, ink in
            context.palm(210, base: 129, height: 44, lean: 2, ink)
            for center in [66.0, 96.0, 160.0, 188.0] {
                context.disc(CGPoint(x: center, y: 125), 5, ink.leaf)
            }
            context.ground(ink)
        }

        static func car(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let car = context.easternAfricaPlaced(46 + 108 * travel, 129)
            car.fill(
                .easternAfricaCurve([
                    (0, -4), (0.6, -9), (5, -12), (9, -17), (15, -18.6), (21, -17), (25, -11.6), (31, -10), (33, -6),
                    (32, -3), (16, -2.6), (2, -2.8),
                ]), with: .color(ink.accent))
            car.fill(.polygon([(8, -11.4), (10.6, -15.4), (14.4, -16.4), (14.4, -11.4)]), with: .color(ink.pale))
            car.fill(.polygon([(16, -11.4), (16, -16.4), (20, -15.2), (22.8, -11.4)]), with: .color(ink.pale))
            car.fill(.box(2, -7, 30, 1), with: .color(ink.roof))
            car.disc(CGPoint(x: 31.4, y: -8), 1.4, ink.pale)
            for wheel in [7.4, 25.4] {
                car.disc(CGPoint(x: wheel, y: -3), 3.2, ink.deep)
                car.disc(CGPoint(x: wheel, y: -3), 1.4, ink.pale)
            }
        }
    }
#endif
