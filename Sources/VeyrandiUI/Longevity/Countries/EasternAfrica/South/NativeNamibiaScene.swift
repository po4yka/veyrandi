#if os(iOS)
    import SwiftUI

    enum NativeNamibiaScene {
        static let dunes: NativeCountryDrawing = { context, ink in
            let lit = ink.accent.mix(with: ink.pale, by: 0.16), shade = ink.roof.mix(with: ink.deep, by: 0.42)
            context.easternAfricaShade(
                .easternAfricaCone(40...156, 92...95, top: 86), ink.easternAfricaStraw, from: 96, ink.easternAfricaClay)
            var dune = Path()
            dune.move(to: CGPoint(x: 58, y: 132))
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
            for (start, bend, end) in [
                (CGPoint(x: 152, y: 24), CGPoint(x: 134, y: 62), CGPoint(x: 92, y: 104)),
                (CGPoint(x: 151, y: 38), CGPoint(x: 148, y: 76), CGPoint(x: 112, y: 112)),
            ] {
                inside.fill(
                    Path {
                        $0.move(to: start)
                        $0.addQuadCurve(to: end, control: bend)
                        $0.addQuadCurve(to: start, control: CGPoint(x: bend.x + 5, y: bend.y + 5))
                    }, with: .color(ink.accent.mix(with: ink.roof, by: 0.45)))
            }
        }

        static let pan: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([(30, 136), (58, 121), (104, 115), (160, 112), (232, 110), (232, 136), (120, 140)]),
                with: .color(ink.pale))
            for (left, top, width) in [
                (84.0, 120.0, 22.0), (112.0, 117.4, 30.0), (150.0, 119.0, 26.0), (186.0, 115.6, 22.0),
            ] {
                var cracks = Path.box(left, top, width, 0.9)
                for (share, drop) in [(0.25, -3.0), (0.6, 4.0), (0.85, -2.6)] {
                    let start = left + width * share
                    cracks.addPath(
                        .polygon([(start, top), (start + 1, top), (start + 2.6, top + drop), (start + 1.6, top + drop)])
                    )
                }
                context.fill(cracks, with: .color(ink.stone))
            }
            deadTree(context.easternAfricaPlaced(152, 116, scale: 0.5), ink)
            deadTree(context.easternAfricaPlaced(172, 114.6, scale: -0.36), ink)
        }

        private static func deadTree(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.fill(
                .polygon([(-5.4, 0), (-2.4, -4), (-1.8, -22), (2, -22), (2.4, -4), (6, 0)]), with: .color(ink.deep))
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
            context.fill(
                .easternAfricaCurve([
                    (26, 140), (54, 126), (100, 122), (150, 124.6), (190, 122), (234, 118), (234, 140), (120, 144),
                ]),
                with: .color(ink.roof))
            context.fill(
                .easternAfricaCurve([(120, 134), (150, 127), (190, 125), (234, 121), (234, 136)]),
                with: .color(ink.roof.mix(with: ink.deep, by: 0.3)))
            deadTree(context.easternAfricaPlaced(194, 129, scale: 1.15), ink)
            for (left, width) in [(152.0, 9.0), (163.0, 6.0)] {
                context.easternAfricaShade(
                    .easternAfricaCurve([
                        (left, 129), (left + width * 0.2, 125), (left + width * 0.6, 124), (left + width, 129),
                    ]),
                    ink.stone, from: left + width * 0.55, ink.slope)
            }
            context.ground(ink)
        }

        static func oryx(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let oryx = context.easternAfricaPlaced(48 + 44 * travel, 129, scale: 1.02)
            let coat = ink.slope, distance = 44 * travel / 1.02 + 3
            let walk = NativeEasternAfricaWalk(
                hind: CGPoint(x: 5.4, y: -15), fore: CGPoint(x: 22.6, y: -15.6), width: 5, ankle: 1.9, reach: 4.6,
                lift: 2.4,
                hock: 1.7, toe: 1)
            oryx.easternAfricaPair(walk, distance, near: false, ink.stone, ink.deep)
            oryx.easternAfricaLine([(1.4, -21), (-1.4, -16), (-1.4, -12)], 1.1, ink.deep)
            oryx.fill(.polygon([(-2, -13), (-0.8, -13), (0, -8), (-1.8, -5), (-3.2, -8)]), with: .color(ink.deep))
            oryx.fill(
                .easternAfricaCurve([
                    (0.8, -18), (2.6, -22.6), (9, -23.4), (16, -23), (21, -25), (24.6, -29.6), (27.4, -34), (30.4, -34),
                    (33.6, -30.6), (37, -26.6), (35.6, -24.4), (31.6, -25.8), (29, -24), (27.4, -18.6), (24.6, -14),
                    (19, -12.4), (12, -12.6), (5, -13),
                ]), with: .color(coat))
            oryx.easternAfricaPair(walk, distance, near: true, ink.pale, ink.deep)
            oryx.fill(
                .easternAfricaCurve([(1.4, -17), (3, -21), (8, -20.6), (9, -15), (6.6, -10.6), (4, -10.4), (2.6, -13)]),
                with: .color(coat))
            oryx.fill(
                .easternAfricaCurve([(20.4, -14), (22, -19), (25.6, -18), (25, -12), (22, -11)]), with: .color(coat))
            oryx.fill(
                .polygon([
                    (5.6, -12.2), (7.6, -15.4), (14, -15.6), (24.6, -16), (24.4, -13), (22, -10.6), (20.6, -12.8),
                    (13, -12), (7, -11.4), (5, -9.4),
                ]),
                with: .color(ink.deep))
            head(oryx, ink)
        }

        private static func head(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.easternAfricaLine([(30, -25), (27.6, -19), (25.4, -16)], 1.1, ink.deep)
            context.fill(
                .easternAfricaCurve([
                    (28.6, -33), (30.8, -33.6), (34, -30.2), (36.8, -26.6), (35.4, -24.6), (31.4, -26.4), (29, -29.4),
                ]),
                with: .color(ink.pale))
            context.fill(
                .polygon([(28.8, -34), (31, -34), (34.8, -29.4), (33.6, -28.2), (30.4, -31.4)]), with: .color(ink.deep))
            context.fill(.polygon([(29.4, -31.6), (31, -31), (31.8, -26.2), (30, -26.4)]), with: .color(ink.deep))
            context.fill(.polygon([(27.8, -33.6), (23.6, -35), (26.4, -31.6)]), with: .color(ink.slope))
            context.fill(.polygon([(27.6, -33.4), (29, -33.8), (19, -55)]), with: .color(ink.deep))
            context.fill(.polygon([(29.4, -33.8), (30.8, -33.8), (23, -56)]), with: .color(ink.deep))
        }
    }
#endif
