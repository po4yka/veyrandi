#if os(iOS)
    import SwiftUI

    enum NativeDominicanRepublicScene {
        static let palms = NativeCaribbeanPen.layer { pen, _ in
            for (across, height) in [(112.0, 82.0), (134.0, 70.0), (196.0, 92.0), (214.0, 76.0)] {
                pen.royalPalm(across, base: 112, height: height)
            }
            pen.grove([(92, 116, 24), (106, 112, 22)])
        }

        static let palace = NativeCaribbeanPen.layer { pen, ink in
            let shade = ink.accent.mix(with: ink.stone, by: 0.58)
            pen.box(ink.caribbeanSand, 104, 62, 112, 54)
            pen.box(shade, 204, 62, 12, 54)
            pen.stones(shade, CGRect(x: 105, y: 82, width: 24, height: 14), course: 4.2, block: 6)
            pen.stones(shade, CGRect(x: 191, y: 82, width: 12, height: 14), course: 4.2, block: 6)
            pen.quoins(ink.pale, 104, 63.6, 52, side: 1)
            pen.box(ink.pale, 102.4, 60, 28, 2.4)
            pen.box(ink.pale, 189.6, 60, 28, 2.4)
            pen.box(shade, 104, 62.4, 26, 1)
            pen.box(shade, 190, 62.4, 26, 1)
            pen.balusters(ink.pale, 130, 58.4, 60, 6)
            for (left, top) in [(110.0, 72.0), (120.0, 72.0), (110.0, 98.0), (195.0, 72.0), (195.0, 98.0)] {
                pen.box(ink.pale, left - 1, top - 1, 6, 8.4)
                pen.box(ink.deep, left, top, 4, 6.4)
                pen.box(ink.pale, left + 1.6, top, 0.8, 6.4)
            }
            pen.box(ink.ridge, 130, 66, 60, 50)
            loggia(pen, ink, top: 66, height: 23)
            loggia(pen, ink, top: 91, height: 25)
            for bay in 0..<5 { pen.balusters(ink.pale, 132.4 + Double(bay) * 12, 83, 7.4, 6) }
            pen.box(ink.pale, 129, 89, 62, 2.2)
            pen.box(shade, 129, 91.2, 62, 0.9)
        }

        static let plaza = NativeCaribbeanPen.layer { pen, ink in
            for step in 0..<4 {
                let level = 115 + Double(step) * 2, spread = Double(step) * 2.4
                pen.box(ink.pale, 100 - spread, level, 122 + spread, 1.1)
                pen.box(ink.slope, 100 - spread, level + 1.1, 122 + spread, 0.9)
            }
            pen.shape(ink.stone, [(48, 123), (220, 123), (220, 130), (34, 130)])
            for (left, level, width) in [
                (58.0, 125.0, 18.0), (92.0, 127.2, 24.0), (140.0, 125.0, 20.0), (178.0, 127.2, 24.0),
            ] {
                pen.box(ink.slope, left, level, width, 0.8)
            }
            for across in [70.0, 88.0] {
                pen.shape(ink.roof, [(across - 5, 116), (across + 5, 116), (across + 3.4, 123), (across - 3.4, 123)])
                pen.box(ink.caribbeanCoral, across - 5.8, 114.8, 11.6, 1.8)
                pen.agave(across, base: 115.6, reach: 9)
            }
            pen.context.ground(ink)
        }

        private static func loggia(
            _ pen: NativeCaribbeanPen, _ ink: NativeCountryInk, top: Double, height: Double
        ) {
            var wall = Path.box(130, top, 60, height)
            for bay in 0..<5 {
                let left = 132 + Double(bay) * 12
                let span = Path { path in
                    path.addArc(
                        center: CGPoint(x: left + 4, y: top + 8), radius: 4.1, startAngle: .degrees(180),
                        endAngle: .degrees(0), clockwise: false)
                    path.addRect(CGRect(x: left - 0.1, y: top + 7.9, width: 8.2, height: height))
                }
                wall = wall.subtracting(span)
            }
            pen.fill(ink.caribbeanSand, wall)
            for bay in 0..<6 {
                let across = 130 + Double(bay) * 12
                pen.box(ink.pale, across - 1.4, top + 7, 2.8, 1.5)
                pen.box(ink.pale, across - 1, top + 8, 2, height - 8)
            }
        }

        static func carriage(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink).moved(46 + 90 * travel, 129.4)
            let bounce = 0.4 * sin(travel * 22 * .pi), walk = travel * 11 * .pi
            horse(pen.moved(47, 0, scale: 1.06), walk)
            let cab = pen.moved(0, bounce)
            cab.wire(ink.deep, 1.2, [(20, -9), (30, -11.6), (52, -13.4)])
            cab.shape(ink.ridge, [(-6, -16), (-9, -25), (-3, -31), (7, -31.6), (9.6, -29), (3, -27), (0, -16)])
            cab.wire(ink.mid, 0.9, [(-5, -17), (-6.4, -28.6)])
            cab.wire(ink.mid, 0.9, [(-3, -17), (0.4, -30.4)])
            cab.shape(
                ink.accent,
                [(-8, -16.4), (-1, -16.4), (2, -11), (13, -11), (15, -17), (24, -18), (21, -8), (15, -6), (-4, -6)])
            cab.shape(ink.caribbeanCoral, [(-7, -10), (21.6, -9), (21, -8), (15, -6), (-4, -6)])
            cab.bar(ink.roof, -4, -14.4, 8, 3)
            cab.bar(ink.roof, 14, -16.4, 8, 2.8)
            cab.shape(ink.deep, [(23.4, -18), (25, -24), (26.4, -24), (25, -17.6)])
            cab.box(ink.pale, 11, -19.6, 3, 4)
            cab.box(ink.deep, 10.6, -20.6, 3.8, 1.2)
            pen.wheel(ink.deep, 0, -7, radius: 6.4, turn: travel * 14)
            pen.wheel(ink.deep, 18, -5.2, radius: 4.6, turn: travel * 19)
        }

        private static func horse(_ pen: NativeCaribbeanPen, _ walk: Double) {
            let coat = pen.ink.roof, far = pen.ink.roof.mix(with: pen.ink.deep, by: 0.35)
            pen.leg(far, hoof: pen.ink.deep, hip: (-6, -12), reach: 3.4, phase: walk + 2.4)
            pen.leg(far, hoof: pen.ink.deep, hip: (8, -12), reach: 3.4, phase: walk + 4)
            pen.line(pen.ink.deep, 2.1, [(-10.6, -18), (-13.6, -15), (-13.4, -8 + sin(walk))])
            pen.blob(
                coat,
                [
                    (-11, -15.4), (-9, -19.6), (-3, -19.4), (4, -18.8), (10, -21), (12.6, -16.6), (10, -12), (2, -10.6),
                    (-7, -11),
                ])
            pen.leg(coat, hoof: pen.ink.deep, hip: (-8, -12), reach: 3.6, phase: walk)
            pen.leg(coat, hoof: pen.ink.deep, hip: (9.4, -12), reach: 3.6, phase: walk + 1.6)
            pen.shape(coat, [(5, -19), (10, -27), (14, -31.4), (17.6, -29), (15.4, -23), (12.4, -15)])
            pen.shape(
                coat, [(13, -31), (14.6, -34.4), (16.6, -31.6), (23, -25.4), (22.8, -22.8), (20, -22.4), (15.4, -26)])
            pen.shape(pen.ink.deep, [(13.6, -32), (9, -28), (3.4, -19.4), (7, -20.6), (12, -28)])
            pen.wire(pen.ink.pale, 1, [(8.6, -21.4), (12.2, -16.4)])
            pen.wire(pen.ink.pale, 0.8, [(16.4, -31), (17, -25)])
            pen.wire(pen.ink.deep, 0.8, [(-10, -16), (9.6, -17)])
            pen.oval(pen.ink.deep, 17.4, -28.8, 1.3, 1.3)
        }
    }
#endif
