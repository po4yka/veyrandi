#if os(iOS)
    import SwiftUI

    enum NativeBelizeScene {
        static let sea: NativeCountryDrawing = { context, ink in
            context.americasCloud(ink.haze, 98, base: 46, width: 38)
            context.americasCloud(ink.haze, 60, base: 60, width: 24)
            context.americasShape(ink.mid, [(20, 132), (58, 70), (222, 70), (222, 132)])
            context.americasShape(ink.ridge, [(56, 73), (58, 70), (222, 70), (222, 74), (120, 73)])
            context.americasPill(ink.americasSand, 104, 67.6, 32, 4)
            context.americasFoliage(
                ink.leaf, ink.americasLeafShade, [(110, 62, 7), (117, 60, 8), (128, 62, 8)], floor: 68.4)
            context.americasShape(ink.pale, [(121.4, 68.6), (122, 54), (125, 54), (125.6, 68.6)])
            context.americasBox(ink.roof, 121.8, 58, 3.4, 3)
            context.americasBox(ink.roof, 121, 51.6, 5, 2.6)
            context.americasRipples(ink.slope, [(66, 78, 14), (146, 77, 18), (188, 80, 20), (60, 88, 10)])
        }

        private static func ring(_ width: Double, _ height: Double, wobble: Double) -> NativeAmericasPoints {
            (0..<24).map { index in
                let angle = Double(index) * .pi / 12, grow = 1 + wobble * sin(Double(index) * 2.3)
                return (132 + cos(angle) * width * grow, 97 + sin(angle) * height * grow)
            }
        }

        static let hole: NativeCountryDrawing = { context, ink in
            context.americasBlob(ink.slope, ring(63, 24, wobble: 0.07))
            context.americasBlob(ink.americasSand, ring(50, 18.6, wobble: 0.05))
            context.americasBlob(ink.haze, ring(44, 15.4, wobble: 0.02))
            context.americasBlob(ink.stone, ring(40.6, 13.6, wobble: 0.012))
            context.americasOval(ink.ridge, 95, 85, 74, 24)
            context.americasOval(ink.deep, 98.4, 89, 67.2, 19.4)
            for (left, top, turn) in [(84.4, 104.0, -18.0), (169.6, 91.0, -20.0)] {
                let gap = context.americasPlaced(CGPoint(x: left, y: top), turn: turn)
                gap.americasBox(ink.haze, 0, 0, 10, 2.8)
            }
            let corals: [(Double, Double, Color)] = [
                (89, 90, ink.roof), (96, 84.4, ink.accent), (108, 80.4, ink.leaf), (121, 78.6, ink.roof),
                (138, 78.4, ink.accent), (152, 80, ink.leaf), (163, 83, ink.roof), (178, 97, ink.accent),
                (173, 104, ink.leaf), (160, 110.4, ink.roof), (144, 113, ink.accent), (126, 113.6, ink.leaf),
                (108, 111.6, ink.roof), (96, 107.6, ink.accent), (84.4, 98, ink.leaf),
            ]
            for (center, middle, color) in corals {
                context.americasOval(ink.americasSandShade, center - 2.6, middle - 0.6, 6, 2.8)
                context.americasOval(color, center - 2.6, middle - 1.4, 4.6, 2.6)
            }
            context.americasRipples(ink.pale, [(112, 97, 12), (136, 101, 16), (124, 104, 7)])
        }

        static let caye: NativeCountryDrawing = { context, ink in
            context.americasRipples(ink.slope, [(46, 124, 16), (96, 125, 22), (134, 122, 16)])
            context.americasLand(ink.haze, [(138, 132), (154, 124), (178, 118), (222, 114)])
            context.americasLand(ink.americasSand, [(146, 132), (160, 126), (182, 120), (222, 116)])
            context.americasLand(ink.americasSandShade, [(172, 132), (188, 127), (222, 123)])
            hut(&context, ink)
            context.americasPalm(ink, CGPoint(x: 186, y: 124), height: 84, lean: -7)
            context.americasPalm(ink, CGPoint(x: 193, y: 126), height: 60, lean: 7)
            for (left, top) in [(177.4, 43.0), (180.4, 44.0), (198.4, 68.6)] {
                context.disc(CGPoint(x: left, y: top), 1.7, ink.accent)
            }
            context.americasBush(ink, 178, base: 127, width: 16)
            context.americasGrass(ink.leaf, [(164, 128, 6), (170, 129, 5)])
            context.ground(ink)
        }

        private static func hut(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            for left in [203.0, 212.0, 220.0] { context.americasBox(ink.ridge, left, 112, 1.6, 13) }
            context.americasBox(ink.pale, 201, 96, 24, 15)
            context.americasBox(ink.roof, 199.6, 110.4, 26, 2)
            for left in [204.0, 212.6] {
                context.americasBox(ink.deep, left, 99, 5, 7)
                context.americasBox(ink.roof, left - 1.6, 99, 1.6, 7)
            }
            for top in [101.0, 104.0, 107.0] { context.americasBox(ink.stone, 201, top, 2.2, 0.9) }
            let thatch = ink.americasWood.mix(with: ink.pale, by: 0.3)
            context.americasShape(thatch, [(197, 98), (206, 82), (222, 80), (222, 98)])
            for (left, top) in [
                (204.0, 88.0), (209.0, 85.0), (213.0, 90.0), (218.0, 85.0), (207.0, 93.0), (217.0, 93.0),
            ] {
                context.americasLine(ink.americasWood, 0.9, [(left, top), (left - 1, top + 3)])
            }
            context.americasLine(ink.americasWood, 1.4, [(202, 124.6), (196, 128), (199, 112)])
        }

        static let sloop: NativeCountryTravel = { context, ink, travel in
            let place = CGPoint(x: 10 + 30 * travel, y: 121 + sin(travel * 17) * 0.8)
            context.americasWake(ink, stern: CGPoint(x: place.x + 3, y: 121.6), bow: place.x + 41, travel: travel)
            let local = context.americasPlaced(place, turn: -1.5 + sin(travel * 17 + 1) * 1.8)
            let puff = 2 + sin(travel * 13) * 1
            local.americasLine(ink.ridge, 1.6, [(20, -4), (16, -52)])
            local.americasShape(ink.stone, [(17.4, -45), (24 + puff, -24), (42, -6.4), (24, -7.6)])
            local.americasShape(ink.pale, [(18, -43), (21 + puff, -24), (30, -7.2), (24, -7.6)])
            local.americasShape(
                ink.pale, [(15.4, -50.6), (18.6, -9.4), (-7, -8.6), (-1 - puff, -20), (6 - puff, -34)])
            local.americasShape(ink.stone, [(15.4, -50.6), (18.6, -9.4), (8, -9), (12, -30)])
            for (left, top, right) in [(9.4, -36.0, 16.4), (3.4, -26.0, 17.2), (-2.0, -16.4, 18.0)] {
                local.americasLine(ink.slope, 0.8, [(left - puff * 0.5, top), (right, top + 0.8)])
            }
            local.americasLine(ink.americasWood, 1.6, [(20, -8.4), (-8, -7.6)])
            local.americasShape(ink.pale, [(-3, -6), (32, -6), (43, -8), (36.6, 1.4), (2, 1.4)])
            local.americasShape(ink.leaf, [(-2.4, -4.6), (40.8, -4.8), (39.6, -2.8), (-1.2, -2.8)])
            local.americasShape(ink.roof, [(0.6, -1), (38.2, -1), (36.6, 1.4), (2, 1.4)])
            local.americasBox(ink.americasWood, 4, -9, 12, 3)
            local.americasBox(ink.deep, 6, -8, 2.4, 1.6)
            local.americasBox(ink.deep, 10.4, -8, 2.4, 1.6)
            local.americasLine(ink.ridge, 1.2, [(41, -7.6), (47, -9)])
            local.americasLine(ink.ridge, 1.6, [(-2.4, -6), (-3.4, 1.6)])
        }
    }
#endif
