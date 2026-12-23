#if os(iOS)
    import SwiftUI

    enum NativeBotswanaScene {
        static let delta: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 116, y: 58), radius: 17, ink)
            context.fill(
                .easternAfricaCurve([
                    (52, 114), (74, 107), (92, 108), (110, 101), (132, 103), (150, 97), (180, 100), (228, 95),
                    (236, 124), (60, 124),
                ]), with: .color(ink.leaf.mix(with: ink.pale, by: 0.6)))
        }

        static let island: NativeCountryDrawing = { context, ink in
            fanPalm(context.easternAfricaPlaced(142, 112), height: 78, ink)
            fanPalm(context.easternAfricaPlaced(158, 112), height: 58, ink)
            fanPalm(context.easternAfricaPlaced(128, 114), height: 46, ink)
            context.easternAfricaLine([(196, 114), (195, 92), (186, 78)], 3.4, ink.deep)
            context.easternAfricaLine([(195, 94), (206, 78)], 2.6, ink.deep)
            for (left, top, width) in [(166.0, 60.0, 36.0), (184.0, 50.0, 40.0), (178.0, 68.0, 44.0)] {
                context.fill(
                    Path(ellipseIn: CGRect(x: left, y: top, width: width, height: 24)), with: .color(ink.leaf))
            }
            context.easternAfricaShade(
                .polygon([
                    (166, 116), (169, 104), (172, 100), (173, 88), (176, 78), (179, 90), (182, 99), (184, 106),
                    (188, 116),
                ]), ink.easternAfricaClay, from: 177.4, ink.roof)
            context.fill(
                .easternAfricaCurve([
                    (92, 118), (112, 111), (140, 109), (180, 110), (222, 106), (232, 124), (96, 124),
                ]), with: .color(ink.easternAfricaBush))
        }

        private static func fanPalm(_ context: GraphicsContext, height: Double, _ ink: NativeCountryInk) {
            context.fill(
                .polygon([
                    (-1.2, 0), (-1, -height * 0.4), (-1.8, -height * 0.6), (-0.8, -height), (0.8, -height),
                    (1.8, -height * 0.6), (1, -height * 0.4), (1.2, 0),
                ]), with: .color(ink.deep))
            for blade in 0..<11 {
                let angle = Double.pi * (0.86 + Double(blade) * 0.128), reach = 8 + height * 0.06
                let tip = (cos(angle) * reach, -height + sin(angle) * reach)
                let side = (sin(angle) * 1.9, -cos(angle) * 1.9)
                context.fill(
                    .polygon([
                        (0, -height), (tip.0 * 0.66 + side.0, -height + (tip.1 + height) * 0.66 + side.1), tip,
                        (tip.0 * 0.66 - side.0, -height + (tip.1 + height) * 0.66 - side.1),
                    ]), with: .color(ink.leaf))
            }
            context.disc(CGPoint(x: 0, y: -height), 3.6, ink.leaf)
        }

        static let channel: NativeCountryDrawing = { context, ink in
            context.water(top: 115, from: 32, ink)
            for (center, height) in [(192.0, 26.0), (204.0, 34.0), (215.0, 28.0)] {
                context.easternAfricaPapyrus(center, base: 130, height: height, ink)
            }
            for (left, top) in [(58.0, 125.0), (74.0, 122.4), (170.0, 125.4)] {
                context.fill(Path(ellipseIn: CGRect(x: left, y: top, width: 9, height: 2.6)), with: .color(ink.leaf))
            }
            context.ground(ink)
        }

        static func elephants(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let step = NativeEasternAfricaGait.step(travel, 2)
            elephant(context.easternAfricaPlaced(42 + 46 * travel, 126, scale: 0.56), ink, step)
            elephant(context.easternAfricaPlaced(70 + 50 * travel, 126, scale: 1.06), ink, -step)
        }

        private static func elephant(_ context: GraphicsContext, _ ink: NativeCountryInk, _ step: Double) {
            context.easternAfricaLegs([(9, -14, 6), (25, -14, 6)], step: step, ink.mid)
            context.easternAfricaLine([(1.6, -22), (0, -16), (0.6, -12)], 1, ink.slope)
            context.fill(
                .easternAfricaCurve([
                    (1, -20), (4, -28), (12, -32), (21, -30), (27, -31), (33, -35), (39, -32), (42, -25), (43.4, -15),
                    (44.6, -6), (47, -3.4), (45.6, -1.6), (42, -3), (40, -10), (38, -17), (33, -17), (29, -12),
                    (17, -10), (6, -12),
                ]), with: .color(ink.slope))
            context.easternAfricaLegs([(5.5, -14, 6.6), (22, -14, 6.6)], step: -step, ink.slope)
            context.fill(
                .easternAfricaCurve([(26, -32), (32, -33), (34, -27), (32, -20), (28, -17), (24, -22), (23.6, -28)]),
                with: .color(ink.stone))
            context.fill(.polygon([(37.6, -18), (39.6, -19), (46, -13.6), (45, -12.4)]), with: .color(ink.pale))
            context.disc(CGPoint(x: 37.6, y: -26.4), 0.9, ink.deep)
        }
    }

    enum NativeNamibiaScene {
        static let dunes: NativeCountryDrawing = { context, ink in
            let lit = ink.accent.mix(with: ink.pale, by: 0.16), shade = ink.roof.mix(with: ink.deep, by: 0.42)
            context.fill(
                .easternAfricaCurve([
                    (54, 128), (76, 108), (98, 88), (112, 78), (130, 88), (150, 104), (160, 132), (60, 134),
                ]), with: .color(ink.easternAfricaClay))
            var dune = Path()
            dune.move(to: CGPoint(x: 62, y: 132))
            dune.addCurve(
                to: CGPoint(x: 156, y: 18), control1: CGPoint(x: 104, y: 112), control2: CGPoint(x: 126, y: 40))
            dune.addCurve(
                to: CGPoint(x: 220, y: 72), control1: CGPoint(x: 178, y: 30), control2: CGPoint(x: 196, y: 64))
            dune.addLine(to: CGPoint(x: 220, y: 132))
            dune.closeSubpath()
            context.fill(dune, with: .color(lit))
            var slip = Path()
            slip.move(to: CGPoint(x: 156, y: 16))
            slip.addCurve(
                to: CGPoint(x: 150, y: 74), control1: CGPoint(x: 138, y: 34), control2: CGPoint(x: 172, y: 52))
            slip.addCurve(
                to: CGPoint(x: 148, y: 132), control1: CGPoint(x: 128, y: 94), control2: CGPoint(x: 158, y: 108))
            slip.addLine(to: CGPoint(x: 240, y: 132))
            slip.addLine(to: CGPoint(x: 240, y: 16))
            slip.closeSubpath()
            var inside = context
            inside.clip(to: dune)
            inside.fill(slip, with: .color(shade))
        }

        static let pan: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([
                    (34, 134), (62, 121), (104, 117), (160, 114), (232, 112), (232, 136),
                ]), with: .color(ink.pale))
            for (left, top, width) in [
                (76.0, 124.0, 22.0), (112.0, 121.4, 30.0), (156.0, 125.0, 26.0), (186.0, 119.6, 22.0),
            ] {
                context.fill(.box(left, top, width, 0.9), with: .color(ink.stone))
                context.fill(
                    .polygon([
                        (left + width * 0.6, top), (left + width * 0.6 + 1, top), (left + width * 0.7, top + 4),
                        (left + width * 0.7 - 1, top + 4),
                    ]), with: .color(ink.stone))
            }
            deadTree(context.easternAfricaPlaced(156, 121, scale: 0.6), ink)
        }

        private static func deadTree(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.fill(
                .polygon([(-4.4, 0), (-2, -4), (-1.6, -22), (1.8, -22), (2, -4), (4.8, 0)]), with: .color(ink.deep))
            for (points, width) in [
                ([(0.0, -20.0), (-7.0, -30.0), (-16.0, -34.0), (-21.0, -42.0)], 2.4),
                ([(0.0, -20.0), (3.0, -34.0), (-1.0, -46.0), (3.0, -56.0)], 2.6),
                ([(1.0, -18.0), (12.0, -27.0), (17.0, -38.0), (25.0, -43.0)], 2.4),
                ([(-7.0, -30.0), (-9.0, -42.0), (-14.0, -50.0)], 1.6),
                ([(2.4, -32.0), (10.0, -44.0), (9.0, -53.0)], 1.6),
                ([(-16.0, -34.0), (-26.0, -34.0)], 1.2), ([(12.0, -27.0), (23.0, -30.0)], 1.4),
                ([(0.0, -44.0), (-6.0, -54.0)], 1.2), ([(17.0, -38.0), (17.0, -47.0)], 1.2),
            ] {
                context.easternAfricaLine(points, width, ink.deep)
            }
        }

        static let foreground: NativeCountryDrawing = { context, ink in
            deadTree(context.easternAfricaPlaced(194, 129, scale: 1.15), ink)
            context.ground(ink)
        }

        static func oryx(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let oryx = context.easternAfricaPlaced(46 + 54 * travel, 129, scale: 1.08)
            let step = NativeEasternAfricaGait.step(travel, 2.4)
            oryx.easternAfricaLegs([(5.6, -13, 2.2), (21, -13, 2.2)], step: step, ink.mid)
            oryx.easternAfricaLine([(1, -19), (-2.6, -13), (-2.4, -7)], 1.8, ink.deep)
            oryx.fill(
                .easternAfricaCurve([
                    (0.4, -18), (4, -21.6), (12, -21.4), (19, -23.4), (24, -27), (27, -31.4), (30.4, -30), (35, -24.6),
                    (33.6, -22.8), (28.6, -24.4), (26, -18), (23, -12), (13, -11), (4, -12),
                ]), with: .color(ink.slope))
            oryx.fill(
                .easternAfricaCurve([(4, -12.4), (13, -13.6), (22, -14), (23, -11.6), (13, -10), (5, -10.6)]),
                with: .color(ink.pale))
            oryx.fill(.polygon([(3, -14.4), (23.4, -15.6), (23, -13.4), (4, -12.4)]), with: .color(ink.deep))
            oryx.easternAfricaLegs([(3.8, -13, 2.6), (22, -14, 2.6)], step: -step, ink.pale)
            oryx.fill(
                .polygon([(27.6, -29), (30.6, -29.6), (34.6, -24.4), (33, -23), (29, -24.8)]), with: .color(ink.pale))
            oryx.fill(.polygon([(28.4, -29), (30, -29.4), (32.4, -24), (30.4, -24.2)]), with: .color(ink.deep))
            oryx.easternAfricaLine([(27.6, -31), (18, -50)], 1.1, ink.deep)
            oryx.easternAfricaLine([(28.6, -31), (21, -51)], 1.1, ink.deep)
        }
    }
#endif
