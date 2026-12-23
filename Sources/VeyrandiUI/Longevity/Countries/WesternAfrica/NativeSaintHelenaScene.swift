#if os(iOS)
    import SwiftUI

    enum NativeSaintHelenaScene {
        static let ladder: NativeCountryDrawing = { context, ink in
            context.westAfricaShape(ink.mid, [(26, 132), (42, 106), (120, 106), (120, 132)])
            context.westAfricaShape(
                ink.slope, [(56, 122), (68, 98), (78, 84), (90, 78), (100, 82), (112, 98), (130, 122)])
            context.westAfricaShape(ink.stone, [(68, 98), (78, 84), (90, 78), (88, 92), (80, 104), (74, 116)])
            context.westAfricaShape(
                ink.mid,
                [
                    (86, 132), (100, 116), (112, 98), (128, 82), (144, 62), (158, 48), (172, 30), (180, 25), (220, 22),
                    (220, 132),
                ])
            context.westAfricaShape(
                ink.ridge, [(196, 23), (220, 22), (220, 132), (170, 132), (184, 104), (180, 84), (198, 60), (192, 42)])
            for points in [
                [(150.0, 78.0), (168.0, 72.0), (188.0, 74.0)], [(140.0, 96.0), (160.0, 92.0), (184.0, 94.0)],
                [(170.0, 52.0), (184.0, 48.0), (196.0, 50.0)],
            ] {
                context.westAfricaLine(ink.slope, 1.4, points)
            }
            context.westAfricaShape(ink.pale, [(103, 124), (113, 124), (190, 25), (181, 25)])
            context.westAfricaShape(ink.stone, [(110, 124), (113, 124), (190, 25), (187.6, 25)])
            for step in 0..<30 {
                let part = (Double(step) + 0.5) / 30
                context.westAfricaBox(ink.ridge, 104.8 + part * 77.8, 124 - part * 99, 6.4, 1)
            }
            context.wall(CGRect(x: 188, y: 12, width: 32, height: 12), ink)
            for merlon in 0..<6 { context.westAfricaBox(ink.pale, 188 + Double(merlon) * 6, 9.4, 3.4, 3) }
            context.windows(CGRect(x: 190, y: 14, width: 28, height: 8), columns: 5, rows: 1, ink.deep)
        }

        static let town: NativeCountryDrawing = { context, ink in
            context.wall(CGRect(x: 152, y: 76, width: 15, height: 52), ink)
            for merlon in 0..<3 { context.westAfricaBox(ink.pale, 152 + Double(merlon) * 5.6, 73, 3.8, 4) }
            context.westAfricaBox(ink.mid, 151, 90, 17, 1.4)
            context.disc(CGPoint(x: 159.5, y: 83.4), 3.4, ink.deep)
            context.disc(CGPoint(x: 159.5, y: 83.4), 2.2, ink.accent)
            context.westAfricaBox(ink.deep, 157.4, 95, 4.2, 9)
            for (index, house) in [(134.0, 104.0, 24.0), (164.0, 98.0, 28.0), (194.0, 102.0, 28.0)].enumerated() {
                let frame = CGRect(x: house.0, y: house.1, width: house.2, height: 129 - house.1)
                context.fill(Path(frame), with: .color([ink.haze, ink.westAfricaClay, ink.pale][index]))
                context.hip(frame, height: 7, index == 1 ? ink.ridge : ink.roof)
                let area = CGRect(x: house.0 + 1, y: house.1 + 3, width: house.2 - 2, height: 8)
                context.windows(area.insetBy(dx: -0.6, dy: -0.8), columns: 4, rows: 1, ink.pale)
                context.windows(area, columns: 4, rows: 1, ink.deep)
                context.windows(area.offsetBy(dx: 0, dy: 11), columns: 4, rows: 1, ink.deep)
            }
        }

        static let lawn: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaMeadow, [(20, 142), (56, 126), (104, 123), (160, 125), (236, 122), (236, 142)])
            for left in [128.0, 188.0] { context.palm(left, base: 128, height: 26, lean: 2, ink) }
            for (left, width) in [(136.0, 13.0), (196.0, 15.0), (208.0, 13.0)] {
                context.westAfricaOval(ink.leaf, left, 129 - width * 0.7, width, width)
            }
            context.ground(ink)
        }

        static func tortoise(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let local = context.westAfricaLocal(30 + 36 * travel, 129)
            local.westAfricaLegs(ink.mid, [(11, -6, 2.4), (25, -6, 0.6)], width: 4.6, reach: 1.4, travel)
            local.westAfricaCurve(
                ink.stone,
                [(28, -9), (33, -15), (37, -20), (42, -19.4), (43.4, -16.4), (40, -14.6), (37, -9), (31, -5)])
            local.westAfricaLegs(ink.stone, [(6, -7, 0.4), (29, -7, 2.8)], width: 5, reach: 1.4, travel)
            local.westAfricaCurve(
                ink.westAfricaThatchShade,
                [(0, -7), (2.4, -15), (9, -21.4), (18, -23.4), (27, -20.6), (33, -13), (35, -7), (24, -5), (10, -5)])
            for points in [
                [(5.0, -9.0), (6.0, -14.4), (11.0, -14.8), (12.4, -9.0)],
                [(14.0, -9.0), (13.0, -15.0), (21.6, -15.0), (21.0, -9.0)],
                [(22.8, -9.0), (23.6, -14.8), (28.4, -14.0), (30.4, -9.0)],
                [(9.6, -16.4), (13.0, -20.6), (22.0, -20.8), (25.6, -16.4)],
            ] {
                local.westAfricaShape(ink.westAfricaThatch, points)
            }
            local.disc(CGPoint(x: 40.4, y: -17.6), 0.7, ink.deep)
        }
    }
#endif
