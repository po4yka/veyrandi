#if os(iOS)
    import SwiftUI

    enum NativeMauritaniaScene {
        static let monolith: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(ink.stone, [(50, 122), (56, 98), (66, 88), (78, 90), (86, 104), (92, 122)])
            context.westAfricaCurve(ink.mid, [(70, 88), (78, 90), (86, 104), (92, 122), (76, 122), (77, 104)])
            context.sun(CGPoint(x: 94, y: 48), radius: 15, ink)
            let rock = Path.westAfricaCurve([
                (86, 132), (92, 104), (106, 78), (126, 56), (150, 44), (176, 40), (204, 45), (230, 60), (244, 132),
            ])
            context.fill(rock, with: .color(ink.slope))
            var clipped = context
            clipped.clip(to: rock)
            clipped.westAfricaCurve(
                ink.mid, [(186, 34), (194, 58), (186, 80), (200, 104), (194, 136), (250, 136), (250, 34)])
            for points in [
                [(110.0, 70.0), (102.0, 90.0), (98.0, 112.0), (106.0, 112.0), (113.0, 90.0), (124.0, 60.0)],
                [(144.0, 42.0), (136.0, 66.0), (130.0, 96.0), (142.0, 98.0), (147.0, 68.0), (156.0, 40.0)],
            ] {
                clipped.westAfricaCurve(ink.pale, points)
            }
            for points in [
                [(130.0, 50.0), (122.0, 74.0), (118.0, 104.0), (125.0, 102.0), (130.0, 74.0), (138.0, 48.0)],
                [(166.0, 38.0), (161.0, 62.0), (159.0, 90.0), (168.0, 90.0), (171.0, 62.0), (176.0, 36.0)],
            ] {
                clipped.westAfricaCurve(ink.mid, points)
            }
            clipped.westAfricaCurve(ink.ridge, [(210, 40), (212, 68), (206, 92), (216, 120), (250, 126), (250, 40)])
        }

        static let dunes: NativeCountryDrawing = { context, ink in
            context.westAfricaShape(
                ink.haze,
                [
                    (30, 132), (56, 118), (84, 110), (104, 106), (124, 112), (150, 104), (172, 99), (196, 106),
                    (220, 98),
                    (220, 132),
                ])
            context.westAfricaCurve(
                ink.stone, [(104, 106), (112, 111), (108, 118), (116, 128), (152, 128), (136, 116)])
            context.westAfricaCurve(ink.stone, [(172, 99), (180, 106), (176, 114), (186, 126), (214, 126), (200, 110)])
            context.westAfricaLine(ink.deep, 1.8, [(204, 112), (203, 100), (198, 90)])
            context.westAfricaLine(ink.deep, 1.3, [(203, 100), (210, 91)])
            context.westAfricaOval(ink.leaf, 188, 83, 18, 7)
            context.westAfricaOval(ink.leaf, 199, 86, 17, 6.4)
        }

        static let track: NativeCountryDrawing = { context, ink in
            context.westAfricaShape(ink.ridge, [(2, 132), (9, 126.4), (220, 126.4), (220, 132)])
            context.westAfricaBox(ink.stone, 8, 125.6, 212, 1.4)
            context.ground(ink)
        }

        static func oreTrain(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let local = context.westAfricaLocal(10 + 40 * travel, 125.8)
            for car in 0..<4 {
                let left = Double(car) * 20
                local.westAfricaCurve(
                    ink.deep,
                    [(left + 1.4, -10), (left + 5, -14), (left + 9, -13), (left + 13, -14.6), (left + 16.8, -10)])
                local.westAfricaShape(
                    ink.roof, [(left, -11), (left + 18, -11), (left + 15.6, -2.6), (left + 2.4, -2.6)])
                local.westAfricaBox(ink.westAfricaClayShade, left - 0.4, -11.6, 18.8, 1.6)
                for rib in [6.0, 11.0] { local.westAfricaBox(ink.westAfricaClayShade, left + rib, -10, 1, 7.4) }
                local.westAfricaBox(ink.deep, left + 16, -3.4, 5, 1.2)
                for wheel in [4.0, 14.0] { local.disc(CGPoint(x: left + wheel, y: -1.6), 1.7, ink.deep) }
            }
            local.westAfricaShape(
                ink.accent,
                [(81, -2.6), (81, -13.4), (98, -13.4), (99, -17), (107, -17), (109, -12), (116, -11), (117, -2.6)])
            local.westAfricaBox(ink.deep, 100.6, -15.4, 5.4, 4)
            local.westAfricaBox(ink.pale, 81, -7, 35.8, 1.8)
            for vent in 0..<5 { local.westAfricaBox(ink.deep, 83.4 + Double(vent) * 2.8, -12, 1.3, 3.6) }
            for wheel in [85.0, 89.4, 107.0, 111.4] { local.disc(CGPoint(x: wheel, y: -1.7), 1.8, ink.deep) }
        }
    }
#endif
