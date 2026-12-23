#if os(iOS)
    import SwiftUI

    enum NativeUruguayScene {
        static let city: NativeCountryDrawing = { context, ink in
            context.americasCloud(ink.haze, 72, base: 44, width: 40)
            context.americasCloud(ink.haze, 170, base: 28, width: 34)
            context.americasLand(ink.haze, [(34, 132), (52, 112), (70, 104), (92, 100), (140, 98)])
            for (left, top, width) in [(78.0, 92.0, 14.0), (94.0, 84.0, 16.0), (112.0, 94.0, 14.0)] {
                context.americasBox(ink.stone, left, top, width, 122 - top)
                context.americasBox(ink.slope, left + width - 4, top, 4, 122 - top)
                context.windows(
                    CGRect(x: left + 2, y: top + 3, width: width - 7, height: 116 - top), columns: 2, rows: 4, ink.mid)
                context.americasBox(ink.slope, left - 1, top - 1.4, width + 2, 1.8)
            }
            context.americasFoliage(
                ink.leaf, ink.americasLeafShade,
                [(56, 113, 11), (66, 108, 14), (80, 106, 15), (94, 107, 14), (108, 107, 14), (120, 108, 13)], floor: 125
            )
        }

        static let palace: NativeCountryDrawing = { context, ink in
            wing(&context, ink)
            shaft(&context, ink)
            crown(&context, ink)
        }

        private static func wing(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            context.americasBox(ink.stone, 162, 64, 60, 60)
            for column in 0..<6 {
                let left = 166 + Double(column) * 8.6
                for row in 0..<4 {
                    context.americasBox(ink.ridge, left, 71 + Double(row) * 8.4, 4.4, 5.4)
                    if row % 2 == 1 { context.americasBox(ink.pale, left - 1, 77 + Double(row) * 8.4, 6.4, 1.2) }
                }
                context.americasBox(ink.pale, left - 2.4, 66, 1.4, 40)
            }
            context.americasBox(ink.pale, 161, 63, 61, 2.4)
            context.americasBox(ink.slope, 162, 65.4, 60, 1)
            context.americasBox(ink.pale, 161, 104.6, 61, 2)
            for left in [166.0, 180.0, 194.0] {
                context.americasBox(ink.stone, left, 56, 8, 7.4)
                context.americasBox(ink.ridge, left + 2.6, 58, 2.8, 4)
                context.americasShape(ink.mid, [(left - 1, 56.4), (left + 4, 50.6), (left + 9, 56.4)])
            }
            context.americasBox(ink.pale, 207, 46, 15, 78)
            context.americasBox(ink.stone, 217, 46, 5, 78)
            for row in 0..<6 { context.americasPill(ink.ridge, 211, 52 + Double(row) * 8.6, 4, 5.6) }
            context.americasBox(ink.slope, 205.6, 45, 17, 2.2)
            context.dome(214.6, base: 45.4, width: 16, height: 10, ink.mid)
            context.americasLine(ink.ridge, 1, [(214.6, 36), (214.6, 30)])
            arcade(&context, ink, from: 163, count: 6)
        }

        private static func arcade(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, from left: Double, count: Int
        ) {
            for index in 0..<count {
                let place = left + Double(index) * 9.8
                context.americasPill(ink.deep, place + 1.4, 109, 7, 10)
                context.americasBox(ink.deep, place + 1.4, 113, 7, 11)
            }
        }

        private static func shaft(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            context.americasBox(ink.pale, 132, 40, 32, 84)
            context.americasBox(ink.stone, 155, 40, 9, 84)
            for left in [131.0, 159.6] {
                context.americasBox(left < 140 ? ink.pale : ink.slope, left, 42, 5.4, 64)
                for row in 0..<8 { context.americasBox(ink.ridge, left + 1.7, 47 + Double(row) * 7.2, 2, 4) }
            }
            for row in 0..<8 {
                let top = 47 + Double(row) * 7.2
                for column in 0..<4 { context.americasBox(ink.ridge, 139 + Double(column) * 5, top, 2.8, 4.6) }
                if row % 3 == 2 { context.americasBox(ink.slope, 137, top + 5.2, 22, 1) }
            }
            for top in [103.0, 105.6] { context.americasBox(top < 104 ? ink.slope : ink.stone, 130, top, 36, 1.8) }
            for index in 0..<3 {
                let place = 133.6 + Double(index) * 10
                context.americasPill(ink.deep, place, 109, 7.4, 10)
                context.americasBox(ink.deep, place, 113, 7.4, 11)
            }
        }

        private static func crown(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            context.americasBox(ink.slope, 129.6, 40, 36.8, 2.4)
            context.americasBox(ink.pale, 140, 20, 16, 20)
            context.americasBox(ink.stone, 151, 20, 5, 20)
            for left in [142.0, 146.4, 151.4] { context.americasPill(ink.ridge, left, 24, 2.8, 9) }
            for (left, front) in [(129.0, true), (158.6, true)] {
                context.americasBox(front ? ink.pale : ink.stone, left, 28, 8.4, 12.4)
                context.americasBox(ink.stone, left + 5.8, 28, 2.6, 12.4)
                for offset in [1.4, 4.4] { context.americasPill(ink.ridge, left + offset, 31, 2, 6) }
                context.americasBox(ink.slope, left - 0.8, 27, 10, 1.6)
                context.dome(left + 4.2, base: 27.4, width: 9, height: 7, ink.mid)
                context.americasLine(ink.ridge, 0.9, [(left + 4.2, 21), (left + 4.2, 17)])
            }
            context.americasBox(ink.slope, 138.6, 18.6, 18.8, 2)
            context.dome(148, base: 19, width: 15.6, height: 7.4, ink.mid)
            context.americasShape(ink.ridge, [(150, 11.8), (153.6, 14), (155.8, 19), (151, 19)])
            context.americasBox(ink.pale, 145.4, 7.4, 5.2, 5)
            context.americasBox(ink.ridge, 147, 8.4, 2, 4)
            context.americasShape(ink.mid, [(144.4, 7.8), (148, 4), (151.6, 7.8)])
            context.americasLine(ink.ridge, 0.9, [(148, 4.6), (148, 1.4)])
        }

        static let plaza: NativeCountryDrawing = { context, ink in
            context.americasLand(ink.leaf, [(28, 132), (50, 125), (90, 123), (222, 122.6)])
            context.americasPalm(ink, CGPoint(x: 119, y: 124), height: 62, lean: -4)
            context.americasPalm(ink, CGPoint(x: 100, y: 124), height: 44, lean: 3)
            context.americasPalm(ink, CGPoint(x: 212, y: 125), height: 40, lean: 2)
            for (left, width) in [(76.0, 40.0), (124.0, 42.0), (174.0, 34.0)] {
                context.americasBox(ink.stone, left, 121.6, width, 3.4)
                context.americasBox(ink.pale, left - 1, 120.4, width + 2, 1.6)
            }
            for center in [140.0, 190.0] {
                context.americasBox(ink.ridge, center - 0.8, 98, 1.6, 27)
                context.americasLine(
                    ink.ridge, 1.1, [(center - 5, 101), (center - 5, 99), (center + 5, 99), (center + 5, 101)])
                for offset in [-5.0, 0.0, 5.0] {
                    context.disc(CGPoint(x: center + offset, y: offset == 0 ? 95 : 98), 2.3, ink.accent)
                }
            }
            context.americasLand(ink.slope, [(36, 132), (66, 127), (110, 125.6), (222, 125.4)])
            context.americasRipples(ink.pale, [(84, 127, 12), (120, 127, 14), (158, 127, 14), (196, 127, 14)])
            context.ground(ink)
        }

        static let cachila: NativeCountryTravel = { context, ink, travel in
            let distance = 52 * travel
            let local = context.americasPlaced(CGPoint(x: 12 + distance, y: 129 + sin(travel * 48) * 0.3))
            local.americasTire(ink, CGPoint(x: 0.6, y: -13), radius: 4.8, turn: 0)
            cabin(local, ink)
            hood(local, ink)
            local.americasBend(
                ink.deep, 2.6,
                [
                    (3, -6), (6, -11), (12, -12.4), (18, -9.6), (21, -5.4), (34, -5.4), (37, -10), (43, -12.2),
                    (49.4, -9.6), (52, -5.4),
                ])
            for center in [12.0, 43.4] {
                local.americasTire(
                    ink, CGPoint(x: center, y: -5.6), radius: 5.6,
                    turn: NativeAmericasGait.turn(distance, radius: 5.6))
            }
            local.americasBox(ink.stone, 51, -6.6, 4.4, 1.8)
            local.americasBox(ink.stone, -1.4, -6.6, 5, 1.8)
        }

        private static func cabin(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.americasShape(ink.roof, [(4, -26), (32, -26), (34, -17), (34, -7), (3, -7), (2.4, -18)])
            context.americasShape(ink.americasSandShade, [(2.8, -14), (34, -14), (34, -7), (3, -7)])
            context.americasShape(
                ink.deep, [(3, -25.4), (6, -28), (30, -28), (34.6, -25.4), (34.6, -24.4), (3, -24.4)])
            for (left, width) in [(6.0, 7.0), (14.6, 7.6), (23.8, 6.6)] {
                context.americasBox(ink.pale, left - 0.8, -23.4, width + 1.6, 7.8)
                context.americasBox(ink.deep, left, -22.6, width, 6.2)
                context.americasShape(
                    ink.slope, [(left + 1, -16.4), (left + 3.4, -22.6), (left + 4.8, -22.6), (left + 2.4, -16.4)])
            }
            context.americasLine(ink.pale, 1.4, [(32.2, -24), (34.4, -17)])
            for left in [13.6, 22.8] { context.americasBox(ink.ridge, left, -14.6, 0.8, 7.4) }
            for left in [19.8, 28.6] { context.americasBox(ink.pale, left, -13, 2, 1) }
        }

        private static func hood(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.americasShape(ink.roof, [(33, -18), (49, -17), (52, -14.6), (52, -7), (33, -7)])
            context.americasShape(ink.americasSandShade, [(33, -12.6), (52, -12.2), (52, -7), (33, -7)])
            for left in [36.4, 38.8, 41.2, 43.6] { context.americasBox(ink.deep, left, -15.4, 1, 4.6) }
            context.americasShape(ink.pale, [(49.4, -18), (52.4, -17), (53.6, -7), (50.4, -7)])
            context.americasShape(ink.ridge, [(51, -16), (52, -15.6), (52.8, -8), (51.4, -8)])
            context.disc(CGPoint(x: 48.6, y: -13), 2.8, ink.pale)
            context.disc(CGPoint(x: 49.2, y: -13), 1.7, ink.accent)
        }
    }
#endif
