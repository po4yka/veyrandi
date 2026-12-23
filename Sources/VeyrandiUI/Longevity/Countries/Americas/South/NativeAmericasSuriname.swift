#if os(iOS)
    import SwiftUI

    enum NativeSurinameScene {
        static let green: NativeCountryDrawing = { context, ink in
            context.americasCloud(ink.haze, 170, base: 30, width: 22)
            context.americasLand(ink.haze, [(34, 132), (54, 106), (78, 94), (110, 90), (222, 86)])
            context.americasFoliage(
                ink.leaf, ink.americasLeafShade,
                [(52, 114, 11), (62, 108, 14), (75, 103, 16), (90, 98, 18), (106, 96, 18), (122, 96, 17)], floor: 124)
            context.americasPalm(ink, CGPoint(x: 128, y: 122), height: 58, lean: -3)
        }

        static let cathedral: NativeCountryDrawing = { context, ink in
            let cream = ink.accent.mix(with: ink.pale, by: 0.58)
            for left in [130.0, 204.0] {
                context.americasBox(cream, left, 88, 18, 36)
                context.americasShape(ink.mid, [(left - 1.6, 89), (left + 3, 79), (left + 15, 79), (left + 19.6, 89)])
                context.americasBox(ink.slope, left - 1, 88, 20, 2)
                for place in [3.0, 10.4] { arch(&context, ink, CGRect(x: left + place, y: 96, width: 5, height: 14)) }
                context.americasBox(ink.slope, left, 116, 18, 8)
            }
            context.americasBox(cream, 160, 62, 32, 62)
            context.americasShape(cream, [(160, 62.4), (176, 46), (192, 62.4)])
            context.americasLine(ink.mid, 2.4, [(158.6, 63), (176, 45), (193.4, 63)])
            context.disc(CGPoint(x: 176, y: 72), 8.6, ink.slope)
            context.disc(CGPoint(x: 176, y: 72), 6.8, ink.deep)
            for angle in stride(from: 0.0, to: 180, by: 45) {
                context.americasPlaced(CGPoint(x: 176, y: 72), turn: angle).americasBox(ink.pale, -6.8, -0.5, 13.6, 1)
            }
            context.disc(CGPoint(x: 176, y: 72), 2, ink.pale)
            for left in [166.6, 173.6, 180.6] { arch(&context, ink, CGRect(x: left, y: 86, width: 4.8, height: 10)) }
            context.americasBox(ink.slope, 160, 83, 32, 1.6)
            context.americasBox(ink.slope, 160, 98.4, 32, 2)
            context.americasShape(ink.mid, [(165, 106), (176, 99), (187, 106)])
            context.americasBox(ink.pale, 167, 105.4, 18, 19)
            context.fill(.box(170, 111, 12, 13), with: .color(ink.deep))
            context.dome(176, base: 111.4, width: 12, height: 5, ink.deep)
            context.americasBox(ink.pale, 175.4, 107, 1.2, 17)
            tower(&context, ink, center: 151, cream: cream)
            tower(&context, ink, center: 201, cream: cream)
            context.americasBox(ink.stone, 128, 122, 94, 3)
            context.americasBox(ink.pale, 162, 121.4, 28, 2)
        }

        private static func arch(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect) {
            context.americasPill(ink.slope, frame.minX - 1, frame.minY - 1.2, frame.width + 2, frame.height)
            context.americasBox(ink.slope, frame.minX - 1, frame.midY, frame.width + 2, frame.height / 2 + 1)
            context.americasPill(ink.deep, frame.minX, frame.minY, frame.width, frame.height)
            context.americasBox(ink.deep, frame.minX, frame.midY, frame.width, frame.height / 2)
        }

        private static func tower(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, center: Double, cream: Color
        ) {
            let left = center - 10.5
            context.americasBox(cream, left, 48, 21, 76)
            context.americasBox(cream.mix(with: ink.ridge, by: 0.24), center + 5, 48, 5.5, 76)
            for (top, height) in [(47.0, 2.4), (65.0, 1.8), (83.0, 1.8), (101.0, 2.0), (117.0, 7.0)] {
                context.americasBox(ink.slope, left - 1.2, top, 23.4, height)
            }
            for place in [left, left + 18.6] { context.americasBox(ink.slope, place, 48, 2.4, 76) }
            for top in [52.6, 70.0, 88.0] {
                for place in [-5.2, 1.0] {
                    arch(&context, ink, CGRect(x: center + place, y: top, width: 4, height: 10.4))
                }
            }
            arch(&context, ink, CGRect(x: center - 3, y: 105, width: 6, height: 12))
            for place in [left - 0.6, left + 17.6] {
                context.americasBox(ink.pale, place, 41, 4, 6.4)
                context.americasShape(ink.mid, [(place - 0.8, 41.4), (place + 2, 33), (place + 4.8, 41.4)])
            }
            context.americasShape(
                ink.mid, [(center - 7.6, 47), (center - 3.4, 32), (center, 9), (center + 3.4, 32), (center + 7.6, 47)])
            context.americasShape(ink.ridge, [(center + 1.6, 47), (center, 9), (center + 3.4, 32), (center + 7.6, 47)])
            context.americasShape(
                ink.pale,
                [
                    (center - 3.2, 46), (center - 3.2, 39.6), (center - 0.8, 36.6), (center + 1.6, 39.6),
                    (center + 1.6, 46),
                ])
            context.americasBox(ink.deep, center - 1.8, 40.6, 2, 5.4)
            context.americasLine(ink.ridge, 0.9, [(center, 10), (center, 5)])
        }

        static let houses: NativeCountryDrawing = { context, ink in
            house(&context, ink, left: 84, top: 102, width: 24)
            house(&context, ink, left: 110, top: 97, width: 21)
            context.americasLand(ink.leaf, [(30, 132), (54, 126.6), (96, 124.6), (222, 124.4)])
            context.americasLand(ink.americasSand, [(62, 132), (88, 129), (130, 127.4), (222, 127.4)])
            context.americasBush(ink, 140, base: 127, width: 13)
            context.americasBush(ink, 208, base: 127, width: 16)
            for left in [78.6, 157.0, 195.0] {
                context.americasBox(ink.ridge, left, 106, 1.4, 21)
                context.americasShape(
                    ink.accent, [(left - 1.6, 106), (left - 2.2, 101), (left + 3.6, 101), (left + 3, 106)])
                context.americasBox(ink.ridge, left - 2.6, 99.8, 6.6, 1.4)
            }
            context.americasGrass(ink.americasLeafShade, [(70, 128.6, 5), (116, 127, 5)])
            context.ground(ink)
        }

        private static func house(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, left: Double, top: Double, width: Double
        ) {
            context.americasBox(ink.pale, left, top, width, 126 - top)
            context.americasBox(ink.americasSandShade, left, 121.6, width, 4.4)
            context.americasShape(
                ink.ridge,
                [(left - 2, top + 1), (left + 3, top - 12), (left + width - 3, top - 12), (left + width + 2, top + 1)])
            context.americasBox(ink.pale, left + width / 2 - 3.4, top - 8, 6.8, 8)
            context.americasBox(ink.deep, left + width / 2 - 1.8, top - 6, 3.6, 5)
            context.americasShape(
                ink.mid,
                [
                    (left + width / 2 - 4.8, top - 7.6), (left + width / 2, top - 12.6),
                    (left + width / 2 + 4.8, top - 7.6),
                ])
            for place in [2.8, width - 7.4] {
                context.americasBox(ink.leaf, left + place - 1.6, top + 3.4, 7.8, 7)
                context.americasBox(ink.deep, left + place, top + 3.4, 4.6, 7)
                context.americasBox(ink.pale, left + place + 1.9, top + 3.4, 0.8, 7)
            }
            context.americasBox(ink.leaf, left + width / 2 - 2.4, top + 9, 4.8, 13)
            for row in [2.0, 12.6, 15.6] { context.americasBox(ink.stone, left, top + row, width, 0.8) }
        }

        static let ibises: NativeCountryTravel = { context, ink, travel in
            for (index, seat) in [(0.0, 0.0), (-32.0, -18.0), (-30.0, 21.0)].enumerated() {
                let place = CGPoint(x: 54 + 40 * travel + seat.0, y: 74 - 34 * travel + seat.1)
                fly(
                    context.americasPlaced(place, scale: 1.06, turn: -10), ink,
                    flap: sin(travel * 26 - Double(index) * 1.1))
            }
        }

        private static func fly(_ ibis: GraphicsContext, _ ink: NativeCountryInk, flap: Double) {
            let dark = ink.roof.mix(with: ink.ridge, by: 0.34)
            ibis.americasShape(
                dark, [(3, -1.4), (-2.6, -1.4), (-3.4, -4 - 5 * flap), (0.4, -9 - 9 * flap), (3, -6 - 5 * flap)])
            ibis.americasLine(ink.accent, 1, [(-6, 0.6), (-14, 2.4)])
            ibis.americasLine(ink.accent, 1, [(-6, 1.4), (-13.4, 3.6)])
            ibis.americasShape(ink.roof, [(-5, -1), (-10, -0.6), (-9.6, 1.6), (-5, 1.6)])
            ibis.americasBlob(ink.roof, [(-7, 0), (-3, -2.6), (3, -2.4), (6, -0.6), (3, 2), (-2, 2.6), (-6, 1.8)])
            ibis.americasBend(ink.roof, 1.8, [(4, -0.6), (8, -0.4), (11.4, -2)])
            ibis.americasOval(ink.roof, 10, -3.6, 3.8, 3)
            ibis.americasBend(ink.deep, 1.1, [(13, -2), (17, -1.4), (20, 1.4)])
            ibis.disc(CGPoint(x: 12.2, y: -2.4), 0.6, ink.deep)
            ibis.americasShape(
                ink.roof,
                [
                    (4.4, -0.8), (-2.6, 0.4), (-5.6, -5 * flap), (-6.4, -13 * flap - 1), (-1.6, -11 * flap - 1),
                    (2, -6 * flap - 1),
                ])
            ibis.americasShape(
                ink.deep,
                [(-6.1, -10 * flap - 0.6), (-7.2, -16 * flap - 1), (-3, -14.4 * flap - 1), (-1.6, -11 * flap - 1)])
            ibis.americasBend(dark, 0.8, [(2.4, -0.6), (-0.4, -4 * flap), (-2.4, -9 * flap)])
        }
    }
#endif
