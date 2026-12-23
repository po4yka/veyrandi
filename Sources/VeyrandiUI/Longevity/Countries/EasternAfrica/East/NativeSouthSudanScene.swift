#if os(iOS)
    import SwiftUI

    enum NativeSouthSudanScene {
        static let river: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 96, y: 50), radius: 13, ink)
            for (left, width) in [(76.0, 30.0), (106.0, 40.0), (190.0, 44.0)] {
                context.fill(
                    .easternAfricaCurve([
                        (left, 108), (left + width * 0.12, 103), (left + width * 0.34, 101.4),
                        (left + width * 0.6, 102.6),
                        (left + width * 0.86, 101), (left + width, 108),
                    ]), with: .color(ink.easternAfricaBush))
            }
            context.water(top: 106, from: 30, ink)
        }

        static let homestead: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([(60, 138), (90, 122), (130, 116), (180, 113), (232, 112), (232, 138), (140, 142)]),
                with: .color(ink.leaf))
            tukul(context.easternAfricaPlaced(172, 122), ink)
            for (left, height) in [(136.0, 9.0), (141.0, 8.0), (133.0, 7.0)] {
                context.easternAfricaLine([(left, 124), (left - 0.8, 124 - height)], 1.4, ink.deep)
            }
        }

        private static func tukul(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.easternAfricaShade(.box(-28, -24, 56, 26), ink.easternAfricaClay, from: 8, ink.roof)
            for post in 0..<8 {
                context.fill(.box(-28 + Double(post) * 7.8, -22, 1.6, 24), with: .color(ink.deep))
            }
            context.fill(.easternAfricaDome(-4, base: 2, width: 18, height: 24), with: .color(ink.easternAfricaStraw))
            context.fill(.easternAfricaDome(-4, base: 2, width: 14, height: 20), with: .color(ink.deep))
            for tier in 0..<5 {
                let base = -19 - Double(tier) * 15, half = 43 - Double(tier) * 8.6, even = tier.isMultiple(of: 2)
                let light = even ? ink.easternAfricaStraw : ink.easternAfricaStraw.mix(with: ink.roof, by: 0.24)
                context.easternAfricaShade(
                    .polygon([
                        (-half, base), (-max(half - 11, 2.4), base - 16.6), (max(half - 11, 2.4), base - 16.6),
                        (half, base),
                        (half * 0.5, base + 2.6), (0, base + 3.4), (-half * 0.5, base + 2.6),
                    ]), light, from: 6,
                    even ? ink.easternAfricaClay : ink.easternAfricaClay.mix(with: ink.roof, by: 0.4))
                for tick in 1..<8 {
                    let place = -half + 2 * half * Double(tick) / 8
                    context.easternAfricaLine([(place * 0.93, base - 4.4), (place, base)], 0.9, ink.roof)
                }
            }
            context.fill(.polygon([(-3, -93), (3, -93), (1, -101), (-1, -101)]), with: .color(ink.roof))
            context.fill(.box(-3.6, -94, 7.2, 1.6), with: .color(ink.deep))
        }

        static let swamp: NativeCountryDrawing = { context, ink in
            for (center, height) in [(60.0, 20.0), (213.0, 40.0)] {
                context.easternAfricaPapyrus(center, base: 130, height: height, ink)
            }
            for center in [150.0, 176.0] {
                context.easternAfricaGrass(center, base: 129, height: 8, ink.easternAfricaBush)
            }
            shoebill(context.easternAfricaPlaced(198, 129, scale: -1.1), ink)
            context.ground(ink)
        }

        private static func shoebill(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            for (foot, knee) in [(-3.4, -2.0), (2.6, 3.6)] {
                context.easternAfricaLine(
                    [(knee - 0.8, -14), (knee, -7.4), (foot, -0.6), (foot + 3.4, -0.6)], 1.4, ink.deep)
            }
            context.fill(
                .easternAfricaCurve([
                    (-13, -10), (-9, -20), (-5, -28), (1, -31), (6, -29), (8, -22), (5, -15), (-1, -12.6), (-8, -11.6),
                ]), with: .color(ink.slope))
            context.fill(
                .easternAfricaCurve([(-14, -9), (-9, -20), (-4, -26), (1, -23), (0, -16), (-6, -12.4)]),
                with: .color(ink.ridge))
            for shift in [0.0, 3.4] {
                context.easternAfricaLine([(-9 + shift, -13), (-4 + shift, -19)], 0.9, ink.mid)
            }
            context.fill(
                .easternAfricaCurve([
                    (0, -29), (1.6, -36), (-2.4, -41.6), (3.4, -42), (8, -43), (11.6, -39.6), (11.2, -34.6), (8, -30),
                    (5, -26),
                ]), with: .color(ink.slope))
            context.fill(
                .easternAfricaCurve([
                    (9, -42), (15, -42.6), (20.6, -40), (23, -35), (22.4, -31), (20, -29.6), (14, -28.4), (9.4, -31),
                ]), with: .color(ink.easternAfricaClay))
            context.fill(
                .easternAfricaCurve([(9.6, -34.4), (15, -33.6), (22.6, -32.6), (20, -29.6), (14, -28.4), (9.8, -31)]),
                with: .color(ink.easternAfricaClay.mix(with: ink.deep, by: 0.2)))
            context.fill(.polygon([(21.4, -37), (24, -33), (23, -28.6), (21, -32.4)]), with: .color(ink.deep))
            context.disc(CGPoint(x: 8.4, y: -38.8), 1.5, ink.pale)
            context.disc(CGPoint(x: 8.7, y: -38.8), 0.75, ink.deep)
        }

        static func cattle(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let brown = ink.roof.mix(with: ink.deep, by: 0.35)
            cow(
                context.easternAfricaPlaced(26 + 28 * travel, 128.4, scale: 0.9), ink, 28 * travel / 0.9 + 4, brown,
                ink.roof)
            cow(context.easternAfricaPlaced(66 + 28 * travel, 129.2), ink, 28 * travel, ink.pale, ink.stone)
        }

        private static func cow(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ distance: Double, _ coat: Color, _ spot: Color
        ) {
            let cattle = NativeEasternAfricaCattle(coat: coat, spot: spot, hump: 3.4)
            cattle.draw(context, ink, distance: distance)
            for side in [-1.0, 1.0] { context.fill(horn(side), with: .color(ink.stone)) }
            cattle.face(context, ink)
        }

        private static func horn(_ side: Double) -> Path {
            func spot(_ reach: Double, _ rise: Double) -> CGPoint { CGPoint(x: 29.6 + side * reach, y: -rise) }
            return Path {
                $0.move(to: spot(-0.5, 23.4))
                $0.addCurve(to: spot(12.4, 35), control1: spot(6.4, 23.4), control2: spot(12, 28))
                $0.addCurve(to: spot(16.4, 48), control1: spot(12.8, 40), control2: spot(13.6, 44.6))
                $0.addCurve(to: spot(8.4, 36), control1: spot(11.4, 46), control2: spot(9, 41))
                $0.addCurve(to: spot(-0.5, 28.6), control1: spot(7.6, 31.4), control2: spot(4.4, 29))
                $0.closeSubpath()
            }
        }
    }
#endif
