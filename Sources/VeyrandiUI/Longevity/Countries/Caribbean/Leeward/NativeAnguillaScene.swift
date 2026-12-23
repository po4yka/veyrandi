#if os(iOS)
    import SwiftUI

    enum NativeAnguillaScene {
        static let house = NativeCaribbeanPen.layer { pen, ink in
            pen.grove([(214, 92, 34), (152, 88, 18)])
            kitchen(pen, ink)
            main(pen, ink)
        }

        static let cliff = NativeCaribbeanPen.layer { pen, ink in
            pen.shape(ink.leaf, [(108, 95.6), (116, 92.6), (220, 91.4), (220, 98), (112, 98)])
            fence(pen, ink)
            goat(pen.moved(118.6, 93, scale: 1.16), ink)
            let face = Path.polygon([
                (106, 97), (113, 95.4), (220, 95), (220, 118), (120, 118), (114, 116), (117, 110), (109, 106),
            ])
            pen.fill(ink.caribbeanSand, face)
            let inner = pen.within(face)
            inner.shape(
                ink.accent.mix(with: ink.stone, by: 0.55),
                [(108, 105), (134, 106), (150, 109), (176, 107), (198, 110), (220, 107), (220, 119), (108, 119)])
            for (left, level, width) in [
                (116.0, 99.0, 20.0), (146.0, 101.6, 26.0), (186.0, 99.4, 24.0), (160.0, 112.0, 20.0),
            ] {
                inner.box(ink.pale, left, level, width, 0.9)
            }
            for (across, width) in [(134.0, 9.0), (168.0, 13.0), (204.0, 10.0)] {
                inner.fill(
                    ink.slope,
                    .caribbeanCurve([
                        (across - width / 2, 119), (across - width * 0.4, 113), (across, 110.6),
                        (across + width * 0.44, 113.4),
                        (across + width / 2, 119),
                    ]))
            }
            pen.agave(142, base: 96, reach: 7)
            pen.agave(214, base: 96, reach: 8)
        }

        static let bay = NativeCaribbeanPen.layer { pen, ink in
            pen.sea(ink.caribbeanLagoon, top: 117, from: 18)
            pen.surf(106, 220, 118.4, height: 1.9)
            pen.boulder([(100, 120), (103, 114), (110, 111.6), (117, 115), (119, 120), (110, 121.4)])
            pen.surf(94, 124, 121, height: 1.4)
            pen.swell(ink.slope, [(44, 122, 28), (96, 126, 34), (150, 124, 40)])
            pen.ripples([(40, 125.6, 12), (74, 121, 12), (134, 127, 14), (184, 126, 16)])
            pen.context.ground(ink)
        }

        static func sloop(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let sway = 2.4 * sin(travel * 3 * .pi)
            let sea = NativeCaribbeanPen(context: context, ink: ink).moved(48 + 26 * travel, 123)
            sea.surf(-30 - 8 * travel, -14, 1.6, height: 1.4)
            let pen = sea.moved(0, 0, scale: 0.94, turn: sway - 1.4)
            let main = Path.polygon([(4, -64), (-5, -44), (-16, -24), (-27, -8.6), (4, -9.6)])
            pen.fill(ink.pale, main)
            let cloth = pen.within(main)
            cloth.shape(ink.stone, [(-30, -21), (5, -24), (5, -8), (-30, -8)])
            for level in [-50.0, -38.0, -28.0, -17.0] { cloth.wire(ink.haze, 0.8, [(-28, level + 6), (5, level)]) }
            cloth.shape(ink.roof, [(-30, -13), (5, -14.6), (5, -11), (-30, -9.4)])
            let jib = Path.polygon([(7, -56), (13, -32), (24, -8), (8, -11)])
            pen.fill(ink.stone, jib)
            pen.within(jib).shape(ink.roof, [(6, -17), (25, -14.4), (25, -11.4), (6, -14)])
            pen.wire(ink.ridge, 0.7, [(6, -62), (26, -7)])
            pen.wire(ink.ridge, 1.6, [(5.4, -66), (4.6, -5)])
            pen.wire(ink.ridge, 1.6, [(5, -8.6), (-29, -7.4)])
            pen.wire(ink.ridge, 1.5, [(12, -5.4), (27, -7.4)])
            let hull = Path { path in
                path.move(to: CGPoint(x: -18, y: -6))
                path.addQuadCurve(to: CGPoint(x: 18.6, y: -7), control: CGPoint(x: 0, y: -3))
                path.addQuadCurve(to: CGPoint(x: 11, y: 3.4), control: CGPoint(x: 18, y: 0.6))
                path.addLine(to: CGPoint(x: -14, y: 3.4))
                path.closeSubpath()
            }
            pen.fill(ink.accent, hull)
            pen.within(hull).box(ink.caribbeanCoral, -20, 0.4, 42, 4)
            pen.line(ink.pale, 1.3, [(-17.4, -4.8), (0, -2.8), (18, -5.4)])
            pen.shape(ink.ridge, [(-18, -5.4), (-20.6, -4.6), (-17, 3), (-14.8, 3)])
            sea.surf(-19, 18, 3.4, height: 1.6)
        }

        private static func main(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.box(ink.caribbeanRose, 150, 58, 64, 20)
            pen.box(ink.roof.mix(with: ink.pale, by: 0.32), 196, 58, 18, 20)
            for board in stride(from: 61.0, to: 78, by: 3) { pen.box(ink.caribbeanCoral, 150, board, 64, 0.7) }
            pen.shape(ink.mid, [(146, 59), (163, 37), (170, 37), (198, 59)])
            pen.shape(ink.ridge, [(170, 37), (176, 44.4), (206, 44.4), (218, 59), (198, 59)])
            for row in 1..<5 {
                let level = 37 + Double(row) * 4.4, spread = Double(row) * 3.4
                pen.box(ink.slope, 163 - spread, level, 7.4 + spread * 2.7, 0.8)
            }
            pen.box(ink.pale, 145, 58.4, 74, 1.6)
            pen.shape(ink.stone, [(149, 78), (215, 78), (216, 93), (148, 93)])
            pen.stones(ink.haze, CGRect(x: 150, y: 79, width: 64, height: 13), course: 3.4, block: 5.4)
            pen.box(ink.pale, 148, 77, 68, 1.4)
            for left in [155.0, 203.0] {
                pen.casement(CGRect(x: left, y: 63.4, width: 5.6, height: 10), shutter: ink.leaf)
            }
            pen.box(ink.pale, 178, 62, 9.6, 16)
            pen.box(ink.leaf, 179.4, 63.4, 6.8, 14.6)
            pen.box(ink.caribbeanShade, 182.4, 63.4, 0.8, 14.6)
            for step in 0..<6 {
                let level = 77.6 + Double(step) * 2.6, spread = Double(step) * 1.6
                pen.box(ink.pale, 176 - spread, level, 13.6 + spread * 2, 1.5)
                pen.box(ink.slope, 176 - spread, level + 1.5, 13.6 + spread * 2, 1.1)
            }
        }

        private static func kitchen(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.box(ink.stone, 141, 58, 4, 14)
            pen.box(ink.pale, 140, 57, 6, 1.8)
            pen.box(ink.pale, 129, 77, 21, 16)
            pen.box(ink.stone, 142, 77, 8, 16)
            pen.stones(ink.slope, CGRect(x: 130, y: 78, width: 19, height: 14), course: 3.2, block: 4.6)
            pen.shape(ink.mid, [(126, 78), (136, 68), (142, 68), (152, 78)])
            pen.shape(ink.ridge, [(140, 68), (142, 68), (152, 78), (145, 78)])
            pen.box(ink.pale, 134.4, 81, 6, 12)
            pen.box(ink.slope, 135.6, 82.4, 3.6, 10.6)
        }

        private static func fence(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.box(ink.pale, 130, 88.4, 90, 0.9)
            pen.box(ink.pale, 130, 91.6, 90, 0.9)
            for post in stride(from: 130.0, to: 220, by: 3.2) where !(176..<189).contains(post) {
                pen.shape(
                    ink.pale,
                    [
                        (post, 94), (post, 87.4), (post + 0.9, 86), (post + 1.8, 87.4), (post + 1.8, 94),
                    ])
            }
        }

        private static func goat(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            for (hoof, color) in [
                (-2.6, ink.caribbeanWood), (6.2, ink.caribbeanWood), (-4.8, ink.caribbeanHide), (4, ink.caribbeanHide),
            ] {
                pen.box(color, hoof - 0.8, -5.6, 1.7, 4.6)
                pen.box(ink.deep, hoof - 0.9, -1.4, 1.9, 1.8)
            }
            pen.shape(ink.pale, [(6, -10.4), (9.4, -14.4), (10, -12), (8, -8.4)])
            let coat = Path.caribbeanCurve(
                [(-6.8, -7.4), (-5.6, -11.2), (0, -11.8), (6, -11.8), (8, -8.4), (5.6, -4.6), (-4.6, -4.2)],
                closed: true)
            pen.fill(ink.caribbeanHide, coat)
            pen.within(coat).blob(ink.pale, [(1.4, -13), (6, -13.4), (10, -9), (8, -5.4), (4.4, -7.4), (2.8, -9.6)])
            pen.line(ink.deep, 1.5, [(-5.8, -17), (-4.4, -20.6), (-0.6, -21), (1.6, -18)])
            pen.shape(ink.caribbeanHide, [(-6.8, -7.4), (-8.2, -14), (-4.6, -17.4), (-1.2, -11.2)])
            pen.shape(ink.caribbeanHide, [(-4.4, -17.6), (-8, -18), (-13, -13.8), (-12.2, -11.8), (-7, -12.4)])
            pen.shape(ink.pale, [(-10.6, -15.9), (-13, -13.8), (-12.2, -11.8), (-9.8, -12)])
            pen.shape(ink.ridge, [(-11.4, -12), (-8.8, -12.2), (-10, -7.6)])
            pen.shape(ink.caribbeanWood, [(-5.4, -16.8), (-0.4, -15.4), (-3.4, -13.6)])
            pen.oval(ink.deep, -8, -15.4, 1.3, 1.3)
        }
    }
#endif
