#if os(iOS)
    import SwiftUI

    enum NativeParaguayScene {
        static let plain: NativeCountryDrawing = { context, ink in
            context.americasCloud(ink.haze, 70, base: 34, width: 38)
            context.americasLand(
                ink.slope, [(20, 132), (40, 114), (60, 102), (92, 94), (130, 90), (170, 86), (204, 82), (222, 84)])
            context.americasFoliage(
                ink.leaf, ink.americasLeafShade,
                [
                    (98, 88, 18), (112, 80, 22), (132, 72, 26), (154, 68, 26), (176, 64, 28), (200, 62, 30),
                    (218, 70, 24),
                ],
                floor: 122)
            context.americasPalm(ink, CGPoint(x: 142, y: 100), height: 66, lean: 5)
            lapacho(&context, ink)
        }

        static let mission: NativeCountryDrawing = { context, ink in
            let sand = ink.americasSand, shade = ink.americasSandShade
            context.americasShape(
                shade,
                [
                    (128, 122), (128, 64), (134, 60), (138, 52), (146, 46), (156, 45), (165, 50), (170, 58), (176, 62),
                    (176, 122),
                ])
            context.arches(CGRect(x: 131, y: 52, width: 40, height: 70), count: 1, ink.roof)
            context.americasBox(shade, 131, 72, 40, 2)
            context.americasBox(ink.haze, 147, 58, 8, 10)
            context.americasShape(shade, [(147, 58), (149, 58), (149, 68), (147, 68)])
            pier(
                &context, ink, left: 94,
                crest: [
                    (0, 26), (3.4, 25), (4, 18), (10, 17), (11, 9), (17, 7), (23, 9), (25, 2), (31, 0), (36, 3),
                    (38, 10),
                ])
            pier(
                &context, ink, left: 170,
                crest: [
                    (0, 12), (4, 10), (6, 2), (14, -2), (20, 0), (21, -8), (29, -10), (34, -6), (35, 4), (38, 8),
                ])
            context.americasShape(
                sand, [(212, 122), (212, 78), (215, 78), (215, 88), (220, 88), (220, 122)])
            context.americasBox(shade, 212, 96, 8, 1.4)
            for (left, top, width) in [(98.0, 122.0, 122.0), (92.0, 124.4, 128.0)] {
                context.americasBox(sand, left, top, width, 2.4)
                context.americasBox(shade, left, top + 1.7, width, 0.9)
            }
            context.americasGrass(ink.leaf, [(104, 71, 5), (118, 61, 6), (187, 50, 6), (200, 43, 5), (152, 46, 5)])
        }

        private static func pier(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, left: Double, crest: NativeAmericasPoints
        ) {
            let sand = ink.americasSand, shade = ink.americasSandShade
            context.americasShape(
                sand, [(left, 122)] + crest.map { (left + $0.0, 52 + $0.1) } + [(left + 38, 122)])
            context.americasShape(shade, [(left + 38, 122), (left + 38, 61), (left + 42, 65), (left + 42, 122)])
            for top in [78.0, 82.4] { context.americasBox(top == 78 ? ink.pale : shade, left - 1.4, top, 41, 1.6) }
            context.arches(CGRect(x: left + 8, y: 87, width: 20, height: 35), count: 1, shade)
            context.arches(CGRect(x: left + 11, y: 91, width: 14, height: 31), count: 1, ink.deep)
            context.arches(CGRect(x: left + 14, y: 66, width: 8, height: 11), count: 1, shade)
            for (offset, top, width) in [
                (3.0, 92.0, 4.4), (30.0, 96.0, 5.0), (2.0, 104.0, 5.0), (30.6, 110.0, 4.6), (4.0, 114.0, 3.6),
                (26.0, 70.0, 6.0), (5.0, 73.0, 5.0),
            ] {
                context.americasBox(ink.roof, left + offset, top, width, 1.5)
            }
        }

        private static func lapacho(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            let bloom = ink.roof.mix(with: ink.pale, by: 0.34), dim = ink.roof.mix(with: ink.slope, by: 0.3)
            context.americasLine(ink.ridge, 2.6, [(76, 122), (76, 96)])
            for (side, rise) in [(-10.0, 22.0), (9.0, 24.0), (-4.0, 30.0), (4.0, 32.0)] {
                context.americasLine(ink.ridge, 1.3, [(76, 104), (76 + side, 104 - rise)])
            }
            context.americasFoliage(
                bloom, dim,
                [(63, 76, 15), (89, 74, 16), (69, 64, 17), (83, 62, 18), (76, 56, 17), (76, 72, 15)])
        }

        static let yard: NativeCountryDrawing = { context, ink in
            context.americasLand(ink.leaf, [(18, 132), (40, 122), (76, 118), (130, 124), (222, 122)])
            context.americasLand(ink.americasSand, [(26, 132), (60, 125.4), (120, 126.4), (222, 125.6)])
            for (left, height) in [(58.0, 11.0), (68.0, 16.0), (86.0, 12.0)] {
                context.americasBox(ink.americasSand, left, 120 - height, 5, height)
                context.americasBox(ink.americasSandShade, left + 3.2, 120 - height, 1.8, height)
                context.americasBox(ink.americasSandShade, left - 0.8, 119, 6.8, 2)
                context.americasBox(ink.americasSand, left - 0.8, 118.8 - height, 6.8, 1.6)
            }
            context.americasBush(ink, 212, base: 126, width: 20)
            context.americasGrass(ink.americasLeafShade, [(48, 124, 5), (98, 124, 4), (196, 125, 6)])
            context.ground(ink)
        }

        static let oxCart: NativeCountryTravel = { context, ink, travel in
            let distance = 52 * travel
            let local = context.americasPlaced(CGPoint(x: 6 + distance, y: 129))
            cart(local, ink, distance: distance)
            let brown = ink.americasWood.mix(with: ink.roof, by: 0.3)
            ox(local.americasPlaced(CGPoint(x: 6, y: -1.8)), ink, coat: brown, distance: distance + 5)
            ox(local, ink, coat: ink.pale, distance: distance)
        }

        private static func cart(_ context: GraphicsContext, _ ink: NativeCountryInk, distance: Double) {
            let wood = ink.accent, turn = NativeAmericasGait.turn(distance, radius: 9)
            context.americasBox(ink.americasWood, 26, -13.4, 28, 1.6)
            context.americasLand(
                ink.pale, [(1.6, -15), (0, -27), (5, -35), (14.5, -36), (24, -35), (29, -27), (27.4, -15)], floor: -14)
            context.americasBlob(
                ink.stone, [(20, -35), (27, -32), (28.6, -22), (27.6, -13), (20.4, -13), (22, -24)])
            for left in [6.4, 13.6] {
                context.americasBend(ink.stone, 0.9, [(left, -16), (left - 0.8, -25), (left + 0.6, -32)])
            }
            context.americasBox(wood, 0, -16, 29, 4.4)
            context.americasBox(ink.americasWood, 0, -12.8, 29, 1.4)
            context.disc(CGPoint(x: 14, y: -9), 8, ink.americasWood.mix(with: ink.pale, by: 0.45))
            context.americasWheel((ink.deep, ink.deep), center: CGPoint(x: 14, y: -9), radius: 9, spokes: 8, turn: turn)
        }

        private static func ox(_ context: GraphicsContext, _ ink: NativeCountryInk, coat: Color, distance: Double) {
            let shade = coat.mix(with: ink.mid, by: 0.4)
            legs(context, (shade, ink.deep), hips: [(56.0, 0.0, 1.2), (71.4, 0.5, -1.0)], distance: distance)
            context.americasBend(shade, 1.3, [(50.4, -18), (47.6, -13), (48.4, -7)])
            context.americasOval(ink.ridge, 47.2, -8, 2.4, 3.6)
            context.americasBlob(
                coat,
                [
                    (49.4, -18), (52, -21.6), (59, -20.8), (65, -21), (67.8, -26.6), (71.6, -26.4), (74, -21.4),
                    (78.6, -21), (78, -12.4), (72.6, -8), (64, -7.4), (56, -8.4), (50.2, -10),
                ])
            context.americasBlob(
                shade, [(54, -10.4), (64, -10.8), (74, -12), (80, -13), (78, -7.6), (72, -6.6), (64, -6.8), (56, -8)])
            horns(context, ink)
            context.americasBlob(
                coat,
                [(75, -21), (78.6, -24), (83.6, -22.4), (89, -13), (88.4, -9), (84.4, -8.6), (80, -12), (76.6, -15.6)])
            context.americasBlob(ink.americasSandShade, [(86, -13.6), (89.6, -12.4), (88.8, -8.6), (84.6, -8.6)])
            context.disc(CGPoint(x: 87.8, y: -11), 0.6, ink.deep)
            context.americasShape(shade, [(78, -21.4), (71.6, -20.6), (72.6, -17.6), (77.6, -18.4)])
            context.disc(CGPoint(x: 81.8, y: -18.4), 0.9, ink.deep)
            context.americasShape(ink.roof, [(72.2, -26.6), (74.6, -26), (77.4, -13), (75, -12.4)])
            legs(context, (coat, ink.deep), hips: [(53.0, 0.5, 1.2), (69.0, 0.0, -1.0)], distance: distance)
        }

        private static func horns(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let ivory = ink.americasSand.mix(with: ink.pale, by: 0.4)
            for horn: NativeAmericasPoints in [
                [(79.4, -22.4), (75.4, -24.4), (73.6, -28), (75, -32.4)],
                [(82.4, -22.4), (86.4, -24), (88.2, -28), (86.6, -32.4)],
            ] {
                context.americasBend(ivory, 2, horn)
                context.americasLine(
                    ink.ridge, 1.5, [(horn[3].0 + (80.8 - horn[3].0) * -0.06, horn[3].1 + 1.6), horn[3]])
            }
        }

        private static func legs(
            _ context: GraphicsContext, _ paint: (coat: Color, hoof: Color), hips: [(Double, Double, Double)],
            distance: Double
        ) {
            for (index, leg) in hips.enumerated() {
                let step = NativeAmericasGait.step(
                    distance, stride: 4, phase: leg.1 + 0.25 * Double(index), lift: 1.6)
                context.americasLeg(paint, hip: CGPoint(x: leg.0, y: -10.6), step: step, bend: leg.2, width: 4.2)
            }
        }
    }
#endif
