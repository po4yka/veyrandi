#if os(iOS)
    import SwiftUI

    enum NativeBurkinaFasoScene {
        static let baobab: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(ink.slope, [(56, 136), (92, 118), (140, 108), (190, 106), (230, 110), (230, 140)])
            context.westAfricaCurve(
                ink.mid,
                [
                    (176, 124), (184, 100), (183, 74), (178, 60), (184, 56), (196, 62), (208, 55), (214, 60), (208, 76),
                    (210, 102), (218, 124),
                ])
            context.westAfricaCurve(
                ink.slope, [(182, 122), (188, 98), (187, 72), (184, 62), (192, 66), (195, 90), (194, 122)])
            for (points, width) in [
                ([(184.0, 62.0), (174.0, 48.0), (160.0, 42.0)], 4.0), ([(176.0, 50.0), (178.0, 36.0)], 2.6),
                ([(194.0, 66.0), (195.0, 44.0), (188.0, 28.0)], 4.6), ([(195.0, 46.0), (204.0, 30.0)], 2.6),
                ([(207.0, 62.0), (214.0, 46.0), (224.0, 40.0)], 4.0),
            ] {
                context.westAfricaLine(ink.mid, width, points)
            }
            for (left, top, width) in [
                (148.0, 34.0, 20.0), (166.0, 26.0, 20.0), (178.0, 15.0, 22.0), (196.0, 20.0, 20.0), (208.0, 30.0, 24.0),
            ] {
                context.westAfricaOval(ink.leaf, left, top, width, 13)
            }
        }

        static let houses: NativeCountryDrawing = { context, ink in
            context.westAfricaShape(ink.westAfricaClayShade, [(182, 132), (182, 82), (220, 82), (220, 132)])
            context.westAfricaBox(ink.deep, 182, 80, 38, 3)
            context.westAfricaTeeth(ink.pale, CGRect(x: 184, y: 86, width: 40, height: 9), count: 4, raised: false)
            context.westAfricaTeeth(ink.deep, CGRect(x: 184, y: 98, width: 40, height: 9), count: 4)
            context.westAfricaBox(ink.pale, 182, 108, 38, 1.6)
            context.westAfricaBox(ink.deep, 182, 117, 38, 12)
            let wall = ink.roof.mix(with: ink.pale, by: 0.12)
            context.westAfricaShape(wall, [(126, 132), (131, 62), (181, 62), (186, 132)])
            context.westAfricaShape(ink.westAfricaClayShade, [(166, 62), (181, 62), (186, 132), (168, 132)])
            context.westAfricaBox(ink.deep, 129, 59, 54, 4)
            context.westAfricaTeeth(ink.pale, CGRect(x: 131, y: 66, width: 50, height: 9), count: 7, raised: false)
            context.westAfricaBox(ink.deep, 130, 77, 52, 1.6)
            context.westAfricaBox(ink.deep, 129.4, 81, 53, 13)
            for index in 0..<6 {
                let center = 134 + Double(index) * 8.8
                context.westAfricaShape(
                    ink.pale, [(center - 3.8, 87.5), (center, 82), (center + 3.8, 87.5), (center, 93)])
                context.westAfricaShape(
                    wall, [(center - 1.6, 87.5), (center, 85.2), (center + 1.6, 87.5), (center, 89.8)])
            }
            context.westAfricaBox(ink.pale, 129, 96.6, 54, 1.4)
            context.westAfricaTeeth(ink.deep, CGRect(x: 129, y: 100, width: 55, height: 9), count: 7)
            context.westAfricaShape(ink.deep, [(127.4, 113), (184.6, 113), (186, 132), (126, 132)])
            var door = Path(ellipseIn: CGRect(x: 148, y: 104, width: 18, height: 18))
            door.addRect(CGRect(x: 148, y: 113, width: 18, height: 19))
            context.fill(door, with: .color(ink.pale))
            var opening = Path(ellipseIn: CGRect(x: 151.4, y: 108, width: 11.2, height: 12))
            opening.addRect(CGRect(x: 151.4, y: 114, width: 11.2, height: 18))
            context.fill(opening, with: .color(ink.deep))
        }

        static let yard: NativeCountryDrawing = { context, ink in
            context.westAfricaBox(ink.westAfricaClay, 104, 100, 18, 30)
            context.westAfricaBox(ink.westAfricaClayShade, 115, 100, 7, 30)
            context.westAfricaTeeth(ink.deep, CGRect(x: 104, y: 107, width: 18, height: 7), count: 3)
            context.westAfricaBox(ink.pale, 104, 116, 18, 1.4)
            context.westAfricaShape(ink.westAfricaThatch, [(99, 101), (113, 78), (127, 101)])
            context.westAfricaShape(ink.westAfricaThatchShade, [(113, 78), (127, 101), (115, 101)])
            context.westAfricaLine(ink.westAfricaThatch, 3.4, [(186, 130), (196, 78)])
            for step in 0..<6 {
                let part = Double(step) / 6 + 0.08
                context.westAfricaBox(ink.deep, 185 + part * 10, 129 - part * 51, 4, 1.2)
            }
            context.ground(ink)
        }

        static func cart(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let local = context.westAfricaLocal(4 + 29 * travel, 129)
            for (center, size) in [(6.0, 9.0), (15.0, 11.0), (23.0, 8.0)] {
                local.westAfricaOval(ink.roof, center - size / 2, -15.4 - size, size, size + 1)
                local.westAfricaBox(ink.deep, center - size * 0.24, -16.4 - size, size * 0.48, 1.8)
            }
            local.westAfricaBox(ink.accent, 0, -16, 29, 3)
            local.westAfricaLine(ink.deep, 1.2, [(27, -14), (52, -13)])
            local.disc(CGPoint(x: 14, y: -7), 7, ink.deep)
            local.disc(CGPoint(x: 14, y: -7), 5, ink.stone)
            local.disc(CGPoint(x: 14, y: -7), 1.6, ink.deep)
            local.westAfricaLegs(
                ink.ridge, [(40, -9, 2.4), (54, -9, 0.6)], width: 2.1, reach: 2, travel)
            local.westAfricaLegs(ink.mid, [(38, -10, 0.4), (56, -10, 2.8)], width: 2.4, reach: 2, travel)
            local.westAfricaCurve(
                ink.mid,
                [
                    (35.6, -14), (41, -17), (51, -16.4), (56, -18), (59.6, -23), (64, -23), (68.6, -17.6), (67, -15.6),
                    (62.6, -17), (59, -11.4), (54, -8.6), (43, -8), (36.6, -9.4),
                ])
            local.westAfricaShape(ink.mid, [(60, -22), (58.6, -29), (62, -23)])
            local.westAfricaShape(ink.mid, [(62, -22), (62.6, -29.4), (64.4, -22)])
            local.westAfricaOval(ink.pale, 65, -18.6, 3.8, 3.2)
            local.westAfricaLine(ink.deep, 1, [(35.8, -14), (34, -7.6)])
        }
    }
#endif
