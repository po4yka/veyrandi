#if os(iOS)
    import SwiftUI

    enum NativeNicaraguaScene {
        static let mombacho: NativeCountryDrawing = { context, ink in
            context.americasLand(
                ink.haze,
                [(20, 132), (40, 114), (62, 96), (80, 82), (92, 76), (104, 78), (118, 84), (150, 96), (190, 100)])
            context.americasShape(ink.slope, [(66, 122), (78, 94), (90, 80), (94, 86), (86, 98), (88, 122)])
            context.americasFoliage(
                ink.leaf, ink.americasLeafShade,
                [(50, 114, 11), (57, 109, 12), (66, 104, 14), (76, 99, 16), (88, 95, 17)], floor: 122)
            context.americasPalm(ink, CGPoint(x: 69, y: 122), height: 48, lean: -3)
        }

        static let cathedral: NativeCountryDrawing = { context, ink in
            dome(&context, ink)
            let wall = ink.accent.mix(with: ink.pale, by: 0.56)
            context.americasBox(ink.accent.mix(with: ink.slope, by: 0.5), 86, 66, 86, 5)
            context.americasBox(wall, 86, 72, 86, 50)
            context.americasBox(ink.pale, 84.6, 70, 88, 2.6)
            for index in 0...15 { context.americasBox(ink.pale, 86 + Double(index) * 5.4, 65.6, 1.6, 4.4) }
            context.americasBox(ink.pale, 85, 64.4, 86, 1.6)
            context.americasBox(ink.pale, 86, 92, 86, 1.8)
            for index in 0..<5 {
                let left = 89 + Double(index) * 15
                context.arches(CGRect(x: left + 1, y: 76, width: 9, height: 15), count: 1, ink.pale)
                context.arches(CGRect(x: left + 2.4, y: 78, width: 6.2, height: 13), count: 1, ink.ridge)
                context.arches(CGRect(x: left, y: 97, width: 11, height: 25), count: 1, ink.pale)
                context.arches(CGRect(x: left + 1.6, y: 99.4, width: 7.8, height: 22.6), count: 1, ink.deep)
                context.americasBox(ink.pale, left + 11.6, 73, 1.8, 49)
            }
        }

        private static func dome(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            let wall = ink.accent.mix(with: ink.pale, by: 0.56), shade = ink.accent.mix(with: ink.slope, by: 0.5)
            context.americasBox(wall, 96, 50, 38, 16)
            context.americasBox(shade, 122, 50, 12, 16)
            for index in 0..<5 {
                context.arches(
                    CGRect(x: 98 + Double(index) * 7.2, y: 53, width: 4.6, height: 11), count: 1, ink.ridge)
            }
            context.americasBox(ink.pale, 94.4, 48, 41.2, 2.6)
            context.dome(115, base: 48, width: 37, height: 22, ink.roof)
            context.americasShape(
                ink.americasSandShade,
                [
                    (117, 26.4), (122, 33), (124.4, 40), (125, 48), (133.4, 48), (133.2, 42), (131, 36), (127, 30.6),
                    (122, 27.4),
                ])
            for reach in [-13.0, -5, 5, 13] {
                context.americasBend(
                    ink.pale, 1.2, [(115 + reach * 0.2, 26.6), (115 + reach * 0.98, 32), (115 + reach, 47.6)])
            }
            context.americasBox(ink.pale, 111.6, 19, 6.8, 8)
            context.americasBox(ink.ridge, 113.4, 21, 3.2, 5)
            context.dome(115, base: 19, width: 8, height: 5.4, ink.roof)
            context.americasBox(ink.accent, 114.5, 10, 1, 4)
        }

        static let front: NativeCountryDrawing = { context, ink in
            let wall = ink.accent.mix(with: ink.pale, by: 0.56), shade = ink.accent.mix(with: ink.slope, by: 0.5)
            context.americasBox(wall, 178, 62, 24, 60)
            context.americasShape(ink.pale, [(177, 62), (190, 51), (203, 62)])
            context.americasShape(ink.roof, [(181, 60.6), (190, 53.4), (199, 60.6)])
            context.americasBox(ink.pale, 177, 88, 26, 1.8)
            context.arches(CGRect(x: 184.4, y: 66, width: 9.6, height: 20), count: 1, ink.pale)
            context.arches(CGRect(x: 186, y: 68, width: 6.4, height: 18), count: 1, ink.ridge)
            context.arches(CGRect(x: 182, y: 93, width: 14, height: 29), count: 1, ink.pale)
            context.arches(CGRect(x: 184, y: 96, width: 10, height: 26), count: 1, ink.deep)
            tower(&context, ink, left: 160, wall: wall, shade: shade)
            tower(&context, ink, left: 201, wall: wall, shade: shade)
            context.americasLand(ink.stone, [(24, 132), (52, 123), (110, 121), (222, 121)])
            for (left, top, width) in [(158.0, 119.6, 62.0), (155.0, 121.8, 65.0)] {
                context.americasBox(ink.pale, left, top, width, 2.2)
                context.americasBox(ink.slope, left, top + 1.6, width, 0.8)
            }
            for center in [151.0] {
                context.americasBox(ink.deep, center - 0.6, 102, 1.2, 21)
                context.disc(CGPoint(x: center, y: 100.6), 2.1, ink.accent)
                context.americasBox(ink.deep, center - 1.6, 121.6, 3.2, 1.8)
            }
            context.ground(ink)
        }

        private static func tower(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, left: Double, wall: Color, shade: Color
        ) {
            for (inset, top, height) in [(0.0, 90.0, 32.0), (0.8, 62.0, 27.0), (1.6, 38.0, 23.0)] {
                context.americasBox(wall, left + inset, top, 20 - inset * 2, height)
                context.americasBox(shade, left + 14, top, 6 - inset, height)
                context.americasBox(ink.pale, left + inset, top, 2, height)
                context.americasBox(ink.pale, left + 12.4, top, 2, height)
                context.americasBox(ink.pale, left + inset - 1.6, top - 2, 23.2 - inset * 2, 2.6)
            }
            context.arches(CGRect(x: left + 4.4, y: 42, width: 6, height: 18), count: 1, ink.deep)
            context.arches(CGRect(x: left + 4.4, y: 67, width: 6, height: 17), count: 1, ink.ridge)
            context.arches(CGRect(x: left + 4, y: 97, width: 6.8, height: 17), count: 1, ink.ridge)
            context.americasBox(ink.pale, left + 4.4, 56, 6, 1.4)
            context.americasBox(wall, left + 4, 28, 12, 8.6)
            context.americasBox(ink.ridge, left + 6, 30, 2.6, 6)
            context.americasBox(ink.ridge, left + 11, 30, 2.6, 6)
            context.americasBox(ink.pale, left + 3, 26.4, 14, 1.8)
            context.dome(left + 10, base: 26.4, width: 13, height: 9, ink.roof)
            context.americasBend(ink.pale, 1, [(left + 9, 18), (left + 6.6, 21), (left + 6.6, 26)])
            context.americasBox(ink.accent, left + 9.5, 13.4, 1, 4.6)
        }

        static let carriage: NativeCountryTravel = { context, ink, travel in
            let distance = 58 * travel
            let local = context.americasPlaced(CGPoint(x: 12 + distance, y: 129))
            coach(local, ink, distance: distance)
            horse(local, ink, distance: distance)
        }

        private static func coach(_ context: GraphicsContext, _ ink: NativeCountryInk, distance: Double) {
            context.americasLine(ink.deep, 1.1, [(28, -8), (40, -11), (54, -12)])
            context.americasShape(
                ink.deep, [(1, -13), (0, -22), (3.4, -27), (10, -28.6), (17, -27), (15.6, -25.4), (9, -24), (8, -13)])
            context.americasShape(ink.ridge, [(3, -14), (2.4, -21.6), (5, -25.4), (9, -24), (8, -13)])
            context.americasBox(ink.roof, 7.6, -17, 7, 4)
            context.americasBox(ink.accent, 19, -19.6, 6, 2)
            context.americasShape(
                ink.accent,
                [(1, -14), (17, -14), (18, -17.6), (26, -17.6), (31, -11), (28.4, -10), (25, -8.4), (3, -8.4)])
            context.americasBox(ink.pale, 3, -12.2, 23, 1)
            context.americasShape(ink.roof, [(3, -10), (26, -10), (25, -8.4), (4, -8.4)])
            for (center, radius) in [(7.0, 5.6), (25.0, 4.4)] {
                context.disc(CGPoint(x: center, y: -radius), radius - 0.8, ink.slope)
                context.americasWheel(
                    (ink.deep, ink.deep), center: CGPoint(x: center, y: -radius), radius: radius, spokes: 6,
                    turn: NativeAmericasGait.turn(distance, radius: radius))
            }
        }

        private static func horse(_ context: GraphicsContext, _ ink: NativeCountryInk, distance: Double) {
            let coat = ink.pale, legs = [(39.6, 0.0, 1.0), (54.0, 0.5, -0.8), (38.0, 0.5, 1.0), (52.4, 0.0, -0.8)]
            for leg in legs.prefix(2) {
                let step = NativeAmericasGait.step(distance, stride: 4, phase: leg.1, lift: 2)
                context.americasLeg(
                    (ink.slope, ink.deep), hip: CGPoint(x: leg.0, y: -10), step: step, bend: leg.2, width: 2.8)
            }
            context.americasBend(ink.ridge, 2, [(36.6, -17), (33.4, -14), (33.8, -7)])
            context.americasBlob(
                coat,
                [
                    (35.4, -16.6), (39, -20.4), (45, -18.8), (50, -19.4), (54, -24), (57.4, -29), (61, -27.4),
                    (59.4, -20), (56.4, -12.6), (50, -9.8), (43, -10.4), (37, -10.6),
                ])
            context.americasBlob(ink.stone, [(38, -11.6), (45, -12), (53, -12.6), (56, -13.4), (51, -9), (43, -9.6)])
            context.americasShape(coat, [(57, -27.6), (57.8, -32), (60, -28.4)])
            context.americasBlob(
                coat, [(57, -29), (60.6, -30), (63, -26.8), (66.6, -21.4), (65.4, -19.6), (62.8, -20.4), (58.6, -24)])
            context.americasBend(ink.ridge, 2, [(57.6, -29.6), (53.6, -25.6), (50.8, -19.6)])
            context.disc(CGPoint(x: 61.2, y: -26.6), 0.7, ink.deep)
            context.americasLine(ink.roof, 1, [(62.8, -21), (64.4, -24)])
            context.americasLine(ink.roof, 1.3, [(51.8, -20.4), (55.4, -12.6)])
            context.americasLine(ink.roof, 1.1, [(44, -18.8), (44, -10.6)])
            for leg in legs.suffix(2) {
                let step = NativeAmericasGait.step(distance, stride: 4, phase: leg.1, lift: 2)
                context.americasLeg(
                    (coat, ink.deep), hip: CGPoint(x: leg.0, y: -11), step: step, bend: leg.2, width: 3.2)
            }
        }
    }
#endif
