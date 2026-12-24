#if os(iOS)
    import SwiftUI

    enum NativeCaymanScene {
        static let trees = NativeCaribbeanPen.layer { pen, ink in
            pen.coconut(108, base: 104, height: 56, lean: -9)
            pen.grove([(120, 104, 24), (138, 100, 24), (196, 104, 26)])
            pen.shape(ink.ridge, [(203, 106), (205, 82), (194, 70), (206, 77), (214, 66), (210, 82), (210, 106)])
            pen.canopy(
                CGRect(x: 180, y: 60, width: 34, height: 18), dark: ink.roof.mix(with: ink.deep, by: 0.3),
                body: ink.roof,
                light: ink.caribbeanCoral)
            pen.canopy(
                CGRect(x: 194, y: 50, width: 38, height: 21), dark: ink.roof.mix(with: ink.deep, by: 0.3),
                body: ink.roof,
                light: ink.caribbeanCoral)
        }

        static let house = NativeCaribbeanPen.layer { pen, ink in
            let brown = ink.roof.mix(with: ink.deep, by: 0.5)
            pen.box(ink.pale, 124, 46, 58, 56)
            pen.box(ink.caribbeanSand, 124, 48, 58, 36)
            pen.box(ink.accent.mix(with: ink.stone, by: 0.56), 166, 48, 16, 36)
            for top in [51.0, 70.0] {
                pen.boxes(ink.pale, [128, 138, 160, 170], CGRect(x: 0, y: top, width: 6.4, height: 12.6))
                pen.boxes(ink.deep, [129, 139, 161, 171], CGRect(x: 0, y: top + 1, width: 4.4, height: 11.6))
                pen.box(ink.leaf, 149.6, top, 6.4, 14)
                pen.box(ink.caribbeanShade, 152.4, top, 0.8, 14)
            }
            for deck in [64.0, 83.0] {
                pen.balusters(ink.caribbeanShade, 118, deck - 7, 69, 7.4)
                pen.box(ink.caribbeanShade, 116.6, deck, 72, 2)
                pen.box(ink.leaf, 116.6, deck, 72, 0.9)
            }
            pen.boxes(
                ink.caribbeanShade, [118, 131.4, 144.8, 158.2, 171.6, 185], CGRect(x: 0, y: 46, width: 1.9, height: 38))
            let roof = Path.polygon([(112, 47.6), (134, 24), (172, 24), (194, 47.6)])
            pen.fill(brown, roof)
            let shingles = pen.within(roof)
            shingles.shape(ink.roof.mix(with: ink.deep, by: 0.66), [(172, 20), (166, 50), (196, 50), (196, 20)])
            for row in 0..<5 {
                let level = 28 + Double(row) * 4
                shingles.box(ink.roof.mix(with: ink.deep, by: 0.32), 110, level, 86, 0.8)
            }
            pen.box(ink.pale, 111, 47, 84, 1.3)
            groundFloor(pen, ink)
            stair(pen, ink)
        }

        static let reef = NativeCaribbeanPen.layer { pen, ink in
            pen.shape(
                ink.ridge,
                [
                    (66, 110), (74, 105), (84, 102.4), (96, 103.4), (110, 101.6), (118, 100.6), (190, 100.6),
                    (206, 102), (220, 100), (220, 112),
                ])
            for across in stride(from: 78.0, to: 216, by: 13) {
                pen.shape(ink.mid, [(across, 104), (across + 6, 102.4), (across + 8, 106), (across + 2, 108)])
            }
            iguana(pen.moved(80, 104.4, scale: 0.98), ink)
            pen.sea(ink.caribbeanLagoon, top: 106, from: 14)
            pen.surf(84, 220, 107, height: 1.7)
            pen.swell(ink.caribbeanMint, [(36, 109.6, 30), (92, 111, 40), (152, 110, 34)])
            pen.land(ink.caribbeanSand, [(36, 132), (66, 127), (104, 125.4), (148, 126.6), (184, 124.4), (220, 125)])
            for (left, level) in [(70.0, 128.4), (96.0, 127.6), (120.0, 128.6), (150.0, 128.2)] {
                pen.box(ink.accent.mix(with: ink.stone, by: 0.5), left, level, 12, 0.8)
            }
            coral(pen, ink)
            pen.context.ground(ink)
        }

        private static func groundFloor(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.box(ink.stone, 119, 85, 66, 17)
            pen.box(ink.slope, 170, 85, 15, 17)
            pen.stones(ink.haze, CGRect(x: 120, y: 86, width: 50, height: 15), course: 3.4, block: 5)
            pen.arches(ink.pale, [127.6, 142.6, 157.6, 172], CGRect(x: 0, y: 88, width: 8.8, height: 14))
            pen.arches(ink.deep, [129, 144, 159, 173.4], CGRect(x: 0, y: 89.6, width: 6, height: 12.4))
        }

        private static func stair(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            var flight = Path()
            flight.move(to: CGPoint(x: 100, y: 102.6))
            for step in 0..<7 {
                let left = 100 + Double(step) * 3, top = 100 - Double(step) * 2.5
                flight.addLine(to: CGPoint(x: left, y: top))
                flight.addLine(to: CGPoint(x: left + 3, y: top))
            }
            flight.addLine(to: CGPoint(x: 121, y: 102.6))
            flight.closeSubpath()
            pen.fill(ink.pale, flight)
            pen.wire(ink.pale, 1.4, [(101, 93), (121, 76)])
            for post in 0..<5 {
                let across = 101 + Double(post) * 5
                pen.box(ink.pale, across - 0.5, 93 - Double(post) * 4.2, 1, 8)
            }
            pen.arch(ink.slope, 111, 95, 5.6, 7.6)
        }

        private static func iguana(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.line(ink.ridge, 2, [(5, -4.6), (8.6, -4), (7.8, -0.6), (11, 0)])
            pen.line(ink.ridge, 2, [(-3, -4), (0.6, -4), (-1.6, -0.6), (1.6, 0)])
            for spine in 0..<9 {
                let across = -11 + Double(spine) * 2.5, level = -4.4 - 5.4 * sin(Double(spine) * 0.19)
                pen.shape(ink.ridge, [(across - 1.3, level), (across - 1.4, level - 4.4), (across + 1.5, level)])
            }
            let tail = Path.caribbeanCurve(
                [(-6, -7), (-14, -4.6), (-23, -1), (-31, 0.4), (-23, 1.4), (-13, -0.4), (-6, -1.6)], closed: true)
            pen.fill(ink.mid, tail)
            for band in [-26.0, -20.0, -14.0] { pen.within(tail).box(ink.ridge, band, -8, 2.4, 12) }
            pen.blob(ink.mid, [(-9, -4), (-4, -8.2), (3, -9), (8.6, -9.4), (9, -5), (3, -1.8), (-6, -1.4)])
            pen.blob(ink.slope, [(-6, -2.6), (0, -4.4), (7, -4.4), (3, -1.8), (-4, -1.4)])
            pen.blob(ink.mid, [(5.6, -8), (8.8, -13), (13.4, -14.2), (18.6, -11.4), (18.8, -9), (14, -7.4), (9, -4.6)])
            pen.shape(ink.slope, [(10, -7.2), (16, -8.2), (11.4, -1.6)])
            pen.oval(ink.slope, 11.4, -8.8, 3.6, 3.4)
            pen.oval(ink.pale, 13.6, -11.6, 2.6, 2.2)
            pen.oval(ink.deep, 13.9, -11.6, 1.3, 1.3)
        }

        private static func coral(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            for (across, reach, color) in [(204.0, 9.0, ink.caribbeanCoral), (60.0, 6.0, ink.roof)] {
                for (tip, rise) in [(-0.8, 0.9), (-0.3, 1.4), (0.3, 1.3), (0.9, 0.8)] {
                    pen.line(
                        color, 2,
                        [
                            (across, 129), (across + tip * reach * 0.6, 129 - rise * reach * 0.5),
                            (across + tip * reach, 129 - rise * reach),
                        ])
                }
            }
            pen.oval(ink.accent, 188, 128, 15, 12)
            for bend in [-4.0, 0.0, 4.0] {
                pen.line(ink.caribbeanSand, 0.9, [(186 + bend, 123.4), (188 + bend, 126), (186 + bend, 129)])
            }
            for (across, height) in [(214.0, 12.0), (218.0, 9.0)] { pen.bar(ink.leaf, across, 130 - height, 3, height) }
        }

        static func stingray(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let wave = sin(travel * 7 * .pi), drift = sin(travel * 7 * .pi - 0.9)
            let across = 60 + 74 * travel
            let floor = NativeCaribbeanPen(context: context, ink: ink)
            floor.oval(ink.accent.mix(with: ink.stone, by: 0.6), across - 2, 127.8, 26 + 3 * wave, 1.9)
            let pen = floor.moved(across, 116.6 - 0.8 * wave, scale: 0.98, turn: -2)
            pen.line(ink.deep, 1.5, [(-13, 0), (-22, 1.4 + drift), (-32, 0.4 - drift), (-42, 2.4 + drift * 1.6)])
            pen.shape(ink.deep, [(-22, 1), (-26, -2.4), (-25, 1.6)])
            let disc = Path.caribbeanCurve(
                [
                    (17, 0.4), (10, -4), (3, -8.6 - 1.4 * wave), (-3, -10.4 - 2.6 * wave), (-7, -6 - 1.4 * drift),
                    (-13, -1),
                    (-14, 1), (-9, 4), (-5, 7.4 + 2 * wave), (0, 8.4 + 2.4 * wave), (8, 4.6 + wave),
                ], closed: true)
            pen.fill(ink.ridge, disc)
            let skin = pen.within(disc)
            skin.blob(ink.mid, [(14, 0), (6, -4), (-2, -5), (-10, 0), (-2, 4), (6, 3.6)])
            skin.line(ink.pale, 1.3, [(17, 1.6), (8, 5.4 + wave), (0, 9 + 2.4 * wave), (-6, 7.6 + 2 * wave)])
            pen.line(ink.deep, 1.4, [(11, 0), (2, -0.2), (-13, 0)])
            for (left, level) in [(-4.0, -5.6), (1.0, -6.6), (-1.0, 4.8), (4.0, 3.8), (-8.0, -2.6)] {
                skin.oval(ink.slope, left, level, 1.7, 1.3)
            }
            for side in [-2.2, 2.4] {
                pen.oval(ink.pale, 11, side, 2.6, 2)
                pen.oval(ink.deep, 11.5, side, 1.3, 1.3)
            }
        }
    }
#endif
