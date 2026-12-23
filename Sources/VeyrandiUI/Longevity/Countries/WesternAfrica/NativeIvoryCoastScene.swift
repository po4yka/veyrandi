#if os(iOS)
    import SwiftUI

    enum NativeIvoryCoastScene {
        static let tooth: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.stone,
                [
                    (104, 110), (122, 82), (132, 56), (139, 32), (146, 17), (154, 11), (162, 15), (168, 30), (176, 50),
                    (190, 78), (204, 112),
                ])
            context.westAfricaCurve(
                ink.mid,
                [
                    (154, 11), (162, 15), (168, 30), (176, 50), (190, 78), (204, 112), (166, 112), (162, 84), (152, 66),
                    (156, 44), (150, 28),
                ])
            for points in [
                [(143.0, 32.0), (138.0, 50.0), (130.0, 70.0)], [(147.0, 40.0), (144.0, 60.0), (138.0, 80.0)],
                [(166.0, 40.0), (171.0, 58.0), (180.0, 78.0)],
            ] {
                context.westAfricaLine(ink.pale, 1.5, points)
            }
            context.westAfricaCurve(
                ink.ridge,
                [(56, 138), (84, 104), (112, 86), (136, 84), (160, 92), (186, 78), (212, 66), (236, 70), (236, 140)])
            for (left, top, width) in [
                (92.0, 90.0, 24.0), (112.0, 82.0, 24.0), (132.0, 80.0, 26.0), (154.0, 84.0, 22.0), (172.0, 76.0, 24.0),
                (192.0, 66.0, 34.0),
            ] {
                context.westAfricaOval(ink.westAfricaForest, left, top, width, 50)
            }
        }

        static let bridge: NativeCountryDrawing = { context, ink in
            context.westAfricaShape(ink.mid, [(66, 132), (92, 118), (190, 118), (214, 132)])
            context.westAfricaBox(ink.pale, 104, 123, 18, 0.9)
            context.westAfricaBox(ink.pale, 142, 121, 14, 0.9)
            context.westAfricaBox(ink.pale, 158, 125.6, 18, 0.9)
            for step in 0...16 {
                let part = Double(step) / 16
                let deck = deckPoint(part), rail = CGPoint(x: deck.x, y: deck.y - 11 - 3 * abs(part - 0.5))
                let next = deckPoint(min(part + 1.0 / 16, 1))
                context.westAfricaLine(ink.westAfricaThatch, 0.8, [(rail.x, rail.y), (deck.x, deck.y)])
                context.westAfricaLine(ink.westAfricaThatch, 0.8, [(rail.x, rail.y), (next.x, next.y)])
            }
            let path = stride(from: 0.0, through: 1.0, by: 0.125).map { deckPoint($0) }
            context.westAfricaLine(
                ink.westAfricaThatchShade, 1.4,
                path.enumerated().map { ($1.x, $1.y - 11 - 3 * abs(Double($0) / 8 - 0.5)) })
            context.westAfricaLine(ink.westAfricaThatchShade, 2.6, path.map { ($0.x, $0.y) })
        }

        private static func deckPoint(_ part: Double) -> CGPoint {
            let rest = 1 - part
            return CGPoint(
                x: rest * rest * 74 + 2 * rest * part * 142 + part * part * 210,
                y: rest * rest * 95 + 2 * rest * part * 122 + part * part * 88)
        }

        static let trees: NativeCountryDrawing = { context, ink in
            for (left, right, top) in [(66.0, 77.0, 80.0), (203.0, 219.0, 62.0)] {
                context.westAfricaCurve(
                    ink.ridge,
                    [
                        (left - 5, 133), (left + 1, 112), (left + 1, top), (right - 1, top), (right - 1, 112),
                        (right + 5, 133),
                    ])
            }
            for (left, top, width) in [
                (46.0, 86.0, 24.0), (74.0, 78.0, 22.0), (56.0, 72.0, 28.0), (184.0, 56.0, 28.0), (204.0, 50.0, 30.0),
                (194.0, 42.0, 30.0),
            ] {
                context.westAfricaOval(ink.leaf, left, top, width, width * 0.62)
            }
            for (left, top, width) in [
                (36.0, 119.0, 24.0), (52.0, 115.0, 24.0), (74.0, 119.0, 22.0), (176.0, 119.0, 22.0),
                (190.0, 113.0, 26.0), (206.0, 108.0, 24.0),
            ] {
                context.westAfricaOval(ink.leaf, left, top, width, 26)
            }
            context.ground(ink)
        }

        static func monkey(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let place = deckPoint(0.16 + 0.42 * travel)
            let local = context.westAfricaLocal(place.x - 12, place.y - 1)
            local.westAfricaLine(ink.stone, 1.8, [(2, -9.6), (-4, -13), (-7, -20), (-3, -25), (0.4, -22)])
            local.westAfricaLegs(ink.slope, [(5, -6, 2.4), (16, -6, 0.6)], width: 2.2, reach: 2.4, travel)
            local.westAfricaLegs(ink.stone, [(3.4, -6, 0.4), (18, -7, 2.8)], width: 2.6, reach: 2.4, travel)
            local.westAfricaCurve(
                ink.stone, [(1, -8), (3, -11), (10, -11), (17, -13), (20, -11), (19, -6.4), (11, -5.6), (3, -5)])
            local.disc(CGPoint(x: 21, y: -14), 4, ink.stone)
            local.westAfricaOval(ink.deep, 21.4, -15.4, 4, 4)
            local.disc(CGPoint(x: 23, y: -14.2), 0.6, ink.pale)
        }
    }
#endif
