#if os(iOS)
    import SwiftUI

    enum NativeDjiboutiScene {
        static let plain: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 100, y: 80), radius: 11, ink)
            context.fill(
                .polygon([
                    (44, 126), (66, 114), (86, 107), (104, 109), (126, 100), (150, 104), (178, 98), (220, 102),
                    (220, 126),
                ]),
                with: .color(ink.stone))
            for (left, height) in [(100.0, 13.0), (110.0, 19.0), (118.0, 11.0), (196.0, 22.0), (186.0, 14.0)] {
                context.fill(
                    .polygon([
                        (left - 5, 116), (left - 2.6, 116 - height * 0.6), (left - 1, 116 - height),
                        (left + 1.4, 116 - height * 0.84), (left + 2.6, 116 - height * 0.4), (left + 5.4, 116),
                    ]), with: .color(ink.slope))
            }
        }

        static let chimneys: NativeCountryDrawing = { context, ink in
            spire(
                context, ink,
                [
                    (194, 122), (198, 102), (202, 97), (201, 84), (206, 78), (205, 68), (209, 60), (213, 66), (214, 80),
                    (219, 86), (224, 104), (228, 122),
                ], ridge: [(209, 60), (208, 78), (213, 96), (210, 122)])
            spire(
                context, ink,
                [
                    (120, 122), (124, 106), (128, 100), (127, 88), (131, 82), (130, 74), (134, 66), (138, 72),
                    (138, 84),
                    (142, 90), (143, 102), (149, 110), (152, 122),
                ], ridge: [(134, 66), (133, 84), (138, 100), (134, 122)])
            spire(
                context, ink,
                [
                    (144, 122), (149, 100), (154, 94), (152, 80), (157, 72), (155, 60), (160, 54), (160, 42), (165, 32),
                    (169, 36), (170, 48), (175, 54), (174, 66), (180, 74), (181, 88), (188, 98), (190, 110), (196, 122),
                ], ridge: [(165, 32), (164, 52), (169, 68), (165, 90), (171, 122)])
            for (left, base, width) in [
                (92.0, 121.0, 34.0), (108.0, 115.0, 24.0), (174.0, 121.0, 30.0), (182.0, 114.0, 20.0),
            ] {
                context.easternAfricaCloud(left, base, width: width, ink.haze)
            }
        }

        private static func spire(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ outline: [(Double, Double)],
            ridge: [(Double, Double)]
        ) {
            let light = ink.easternAfricaClay.mix(with: ink.stone, by: 0.5), dark = ink.roof.mix(with: ink.mid, by: 0.6)
            context.fill(.polygon(outline), with: .color(light))
            var shaded = context
            shaded.clip(to: .polygon(outline))
            shaded.fill(.polygon(ridge + [(236, 124), (236, 30)]), with: .color(dark))
            var knobs = Path(), pits = Path()
            for (drop, left, right, size) in [
                (13.0, -4.0, 1.0, 0.7), (24.0, -6.0, 4.0, 1.0), (33.0, 0.0, 9.0, 0.8), (46.0, -10.0, 3.0, 1.3),
                (55.0, -3.0, 11.0, 1.0), (66.0, -14.0, 7.0, 1.4), (77.0, -6.0, 18.0, 1.2),
            ] {
                let axis = ridge[0].0, level = ridge[0].1 + drop
                knobs.addPath(
                    .polygon([
                        (axis + right, level), (axis + right + 6 * size, level + 0.8),
                        (axis + right + 7 * size, level + 2.6),
                        (axis + right + 2.6 * size, level + 3.6 * size),
                    ]))
                pits.addPath(
                    .polygon([
                        (axis + left - 5 * size, level + 1.4), (axis + left, level), (axis + left + 1.2, level + 2),
                        (axis + left - 2.4 * size, level + 4 * size),
                    ]))
            }
            shaded.fill(pits, with: .color(dark.mix(with: light, by: 0.45)))
            shaded.fill(knobs, with: .color(ink.ridge.mix(with: ink.roof, by: 0.3)))
        }

        static let saltLake: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([(34, 137), (56, 122), (96, 117), (150, 119), (232, 115), (232, 138), (120, 139)]),
                with: .color(ink.pale))
            context.fill(
                .easternAfricaCurve([(72, 137), (98, 124.6), (150, 122.8), (232, 121), (232, 138), (140, 139)]),
                with: .color(ink.mid))
            for (left, top, width) in [(118.0, 126.4, 14.0), (156.0, 124.6, 18.0), (190.0, 127.0, 14.0)] {
                context.fill(.box(left, top, width, 0.9), with: .color(ink.pale))
            }
            for (left, base, size) in [(94.0, 128.0, 0.92), (112.0, 127.0, 0.78), (178.0, 128.0, 0.86)] {
                wader(context.easternAfricaPlaced(left, base, scale: size), ink)
            }
            context.ground(ink)
        }

        private static func wader(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.easternAfricaLine([(-0.6, -14), (0.4, -7), (-0.4, 0), (1.8, 0)], 0.9, ink.roof)
            context.easternAfricaLine([(1.8, -14), (4.6, -9), (0.8, -6)], 0.9, ink.roof)
            var neck = Path()
            neck.move(to: CGPoint(x: 5, y: -18))
            neck.addCurve(
                to: CGPoint(x: 7, y: -29), control1: CGPoint(x: 13, y: -19), control2: CGPoint(x: 2, y: -24))
            context.stroke(
                neck, with: .color(ink.easternAfricaClay), style: StrokeStyle(lineWidth: 1.7, lineCap: .round))
            context.fill(
                .easternAfricaCurve([(-9, -13.6), (-4, -19.6), (3, -20.4), (6.4, -17.4), (2.6, -13.4), (-4, -12.6)]),
                with: .color(ink.easternAfricaClay))
            context.fill(
                .easternAfricaCurve([(-9.4, -13.4), (-3, -18), (3, -17), (0, -14)]), with: .color(ink.roof))
            context.fill(.polygon([(-10.4, -12.6), (-4.4, -15), (-4.6, -13)]), with: .color(ink.deep))
            context.disc(CGPoint(x: 8, y: -29.4), 1.9, ink.easternAfricaClay)
            context.fill(.polygon([(8.8, -30.6), (12, -28.4), (11, -25.4), (9.2, -27.8)]), with: .color(ink.deep))
        }

        static func flamingos(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, start) in [(87.0, 106.0), (61.0, 92.0), (63.0, 119.0), (37.0, 106.0)].enumerated() {
                let place = (start.0 + 42 * travel, start.1 - 70 * sin(travel * .pi / 2))
                let size = 0.9 - Double(index) * 0.03
                bird(
                    context.easternAfricaPlaced(place.0, place.1, scale: size), ink,
                    beat: 0.18 + 0.82 * cos(travel * 25 + Double(index) * 1.3))
            }
        }

        private static func bird(_ context: GraphicsContext, _ ink: NativeCountryInk, beat: Double) {
            func wing(_ shift: Double, _ points: [(Double, Double)], _ color: Color) {
                context.fill(.polygon(points.map { ($0.0 + shift, -1 + $0.1 * beat) }), with: .color(color))
            }
            let flight = [(4.4, 0.0), (5.4, -6.0), (2.6, -12.4), (-3.4, -18.0), (-5.0, -12.0), (-5.0, 0.0)]
            let covert = [(4.4, 0.0), (5.4, -6.0), (3.4, -10.6), (-0.4, -8.6), (-2.4, 0.0)]
            wing(2, flight, ink.ridge)
            wing(2, covert, ink.roof)
            context.easternAfricaLine([(-4, 0.4), (-17, 2.4)], 1, ink.roof)
            context.fill(
                .easternAfricaCurve([(-7, 0.6), (-1, -2.4), (6, -1.6), (9, -0.6), (4, 2), (-2, 2.2)]),
                with: .color(ink.easternAfricaClay))
            context.easternAfricaLine([(7, -0.4), (13, 0.4), (18, -0.8)], 1.4, ink.easternAfricaClay)
            context.disc(CGPoint(x: 18.8, y: -1), 1.5, ink.easternAfricaClay)
            context.fill(.polygon([(19.6, -2), (22.8, -0.2), (21.8, 1.4), (19.6, 0)]), with: .color(ink.deep))
            wing(0, flight, ink.deep)
            wing(0, covert, ink.accent)
        }
    }
#endif
