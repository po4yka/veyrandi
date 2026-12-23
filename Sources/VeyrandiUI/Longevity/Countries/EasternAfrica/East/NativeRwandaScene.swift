#if os(iOS)
    import SwiftUI

    enum NativeRwandaScene {
        static let volcanoes: NativeCountryDrawing = { context, ink in
            context.easternAfricaShade(
                .easternAfricaCone(146...256, 203...209, top: 46), ink.mid, from: 207, ink.ridge)
            context.easternAfricaShade(
                .polygon([
                    (46, 132), (66, 104), (80, 82), (88, 68), (93, 60), (97, 64), (101, 53), (106, 60), (111, 55),
                    (117, 66), (128, 84), (140, 132),
                ]), ink.mid, from: 104, ink.ridge)
            let main = Path.easternAfricaCone(70...246, 142...160, top: 28)
            context.easternAfricaShade(main, ink.slope, from: 154, ink.mid)
            var summit = context
            summit.clip(to: main)
            for points in [
                [(152.0, 42.0), (156.0, 30.0), (166.0, 54.0), (172.0, 80.0), (162.0, 66.0)],
                [(138.0, 52.0), (143.0, 48.0), (138.0, 72.0), (124.0, 92.0), (130.0, 72.0)],
            ] {
                summit.fill(.polygon(points), with: .color(ink.mid.mix(with: ink.ridge, by: 0.4)))
            }
            for (left, middle, width) in [
                (112.0, 62.0, 50.0), (150.0, 74.0, 62.0), (76.0, 84.0, 40.0), (188.0, 82.0, 44.0),
            ] {
                context.easternAfricaMist(left, middle, width: width, ink.haze)
            }
        }

        static let terraces: NativeCountryDrawing = { context, ink in
            for (span, peak, color) in [
                (110.0...330.0, CGPoint(x: 206, y: 46), ink.easternAfricaBush),
                (44.0...230.0, CGPoint(x: 128, y: 34), ink.leaf),
            ] {
                let hill = Path.hill(span, peak: peak)
                context.fill(hill, with: .color(color))
                var field = context
                field.clip(to: hill)
                for terrace in 1..<6 {
                    field.stroke(
                        hill.applying(CGAffineTransform(translationX: 0, y: Double(terrace) * 7.4)),
                        with: .color(color.mix(with: ink.pale, by: 0.32)), lineWidth: 2)
                }
            }
            for (left, top) in [(148.0, 91.0), (165.0, 89.0)] {
                context.easternAfricaShade(.box(left, top, 12, 9), ink.easternAfricaClay, from: left + 7, ink.roof)
                context.fill(
                    .polygon([(left - 1.4, top), (left + 2, top - 5), (left + 11, top - 5), (left + 13.4, top)]),
                    with: .color(ink.stone))
                context.fill(.box(left + 1.6, top + 3, 2.6, 6), with: .color(ink.deep))
                context.fill(.box(left + 7.8, top + 3, 2.6, 2.6), with: .color(ink.deep))
            }
            context.easternAfricaCrown([(184, 94, 4.6), (190, 90, 6), (197, 94, 4.6)], ink)
        }

        static let bamboo: NativeCountryDrawing = { context, ink in
            context.easternAfricaBanana(84, base: 126, height: 30, ink)
            context.easternAfricaBanana(170, base: 124, height: 32, ink)
            for (left, height, lean) in [
                (190.0, 54.0, -6.0), (198.0, 68.0, 2.0), (206.0, 60.0, -2.0), (214.0, 74.0, 4.0),
            ] {
                context.easternAfricaLine([(left, 130), (left + lean, 130 - height)], 2.6, ink.easternAfricaStraw)
                for node in 1..<7 {
                    let part = Double(node) / 7, center = left + lean * part, top = 130 - height * part
                    context.fill(.box(center - 1.7, top, 3.4, 1), with: .color(ink.easternAfricaBush))
                    let side = node.isMultiple(of: 2) ? 1.0 : -1.0
                    for (reach, rise) in [(10.0, -4.4), (8.0, 2.4)] {
                        context.fill(
                            .polygon([
                                (center, top), (center + side * reach * 0.45, top + rise * 0.5 - 1.7),
                                (center + side * reach, top + rise),
                                (center + side * reach * 0.5, top + rise * 0.5 + 1.1),
                            ]), with: .color(node % 3 == 0 ? ink.easternAfricaBush : ink.leaf))
                    }
                }
            }
            context.fill(
                .easternAfricaCurve([
                    (30, 137), (62, 127), (120, 125.4), (190, 126), (234, 123), (234, 138), (120, 140),
                ]),
                with: .color(ink.easternAfricaBush))
            for center in [66.0, 152.0, 182.0] {
                context.easternAfricaGrass(center, base: 129, height: 7, ink.leaf)
            }
            context.ground(ink)
        }

        static func gorilla(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let ape = context.easternAfricaPlaced(46 + 46 * travel, 128.6, scale: 1.08)
            let coat = ink.deep, limb = ink.deep.mix(with: ink.ridge, by: 0.42)
            let walk = NativeEasternAfricaWalk(
                hind: CGPoint(x: 7.6, y: -13), fore: CGPoint(x: 26, y: -23), width: 8, ankle: 4.4, reach: 4.2, lift: 2,
                hock: -2, toe: 1.6)
            ape.easternAfricaPair(walk, 46 * travel / 1.08 + 2, near: false, ink.ridge, ink.ridge)
            ape.fill(
                .easternAfricaCurve([
                    (1.6, -11), (2.6, -17), (8, -21.4), (15, -24.4), (21, -28), (24.4, -33.6), (27.6, -37.4),
                    (31.4, -36.6), (34.4, -32.8), (35.4, -29.4), (37.4, -26), (35.6, -23), (31.4, -22.4), (30.4, -17),
                    (25, -12.6), (17, -10.6), (9, -8.4), (4, -7.6),
                ]), with: .color(coat))
            ape.fill(
                .easternAfricaCurve([
                    (3.4, -16), (8, -20.4), (14.6, -23.2), (17.6, -22), (17, -16), (12, -13), (6, -12.4),
                ]), with: .color(ink.stone))
            ape.easternAfricaPair(walk, 46 * travel / 1.08 + 2, near: true, limb, limb)
            ape.fill(
                .easternAfricaCurve([
                    (21.4, -22), (23, -26.4), (27, -27), (30.4, -23.4), (29.6, -18), (25.6, -16), (22, -18),
                ]),
                with: .color(limb))
            ape.fill(
                .easternAfricaCurve([
                    (31.2, -30.6), (34.6, -30.4), (37.2, -26), (35.4, -23.4), (32, -24), (30.6, -27.4),
                ]),
                with: .color(ink.slope))
            ape.fill(.polygon([(30.8, -31.4), (35, -31.2), (35, -29.8), (31, -29.8)]), with: .color(coat))
            ape.disc(CGPoint(x: 33.4, y: -28.8), 0.8, coat)
            ape.disc(CGPoint(x: 36, y: -26.6), 0.7, coat)
            ape.disc(CGPoint(x: 27.6, y: -30), 1.3, ink.slope)
        }
    }
#endif
