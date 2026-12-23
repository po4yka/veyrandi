#if os(iOS)
    import SwiftUI

    enum NativeBermudaScene {
        static let lighthouse = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.haze, [(98, 132), (106, 118), (116, 108), (132, 97), (160, 84), (190, 78), (220, 82)])
            pen.land(ink.caribbeanShade, [(102, 132), (110, 118), (130, 103), (158, 88), (186, 80), (220, 84)])
            pen.grove([(118, 112, 28), (138, 102, 28), (158, 93, 26), (212, 88, 26)])
            tower(pen, ink)
            pen.grove([(176, 90, 24), (200, 90, 22)])
        }

        static let cottages = NativeCaribbeanPen.layer { pen, ink in
            chimney(pen, ink, CGRect(x: 114, y: 88, width: 12, height: 42))
            chimney(pen, ink, CGRect(x: 116, y: 62, width: 7, height: 28))
            pen.box(ink.caribbeanRose, 122, 95, 84, 35)
            pen.box(ink.roof.mix(with: ink.pale, by: 0.3), 178, 95, 28, 35)
            roof(pen, ink, CGRect(x: 119, y: 70, width: 90, height: 25.6))
            pen.box(ink.caribbeanSand, 206, 104, 14, 26)
            pen.box(ink.pale, 203, 100, 17, 4.4)
            pen.box(ink.stone, 203, 103.6, 17, 1)
            for left in [130.0, 146.0, 184.0] {
                pen.casement(CGRect(x: left, y: 102, width: 6.4, height: 11), shutter: ink.leaf)
                pen.box(ink.pale, left - 3.4, 98.6, 13.2, 1.4)
            }
            pen.casement(CGRect(x: 211, y: 108, width: 6.4, height: 10), shutter: ink.leaf)
            door(pen, ink)
            pen.quoins(ink.pale, 122, 95.8, 30, side: 1)
            pen.quoins(ink.pale, 206, 95.8, 30, side: -1)
        }

        static let garden = NativeCaribbeanPen.layer { pen, ink in
            let ring = Path(ellipseIn: CGRect(x: 67.5, y: 90, width: 36, height: 36))
            let gate = Path(ellipseIn: CGRect(x: 72.5, y: 95, width: 26, height: 26))
            let open = pen.outside(gate), view = pen.within(gate)
            let wall = Path.caribbeanCurve([
                (46, 132), (52, 117), (62, 101), (74, 91), (86, 87), (98, 90), (108, 97), (124, 100),
            ])
            var face = wall
            face.addLine(to: CGPoint(x: 124, y: 132))
            face.closeSubpath()
            view.land(ink.haze, [(70, 109), (78, 106.4), (88, 108), (100, 105.6)])
            view.box(ink.caribbeanLagoon, 70, 109.6, 32, 14)
            view.ripples([(76, 112.4, 8), (87, 114.6, 8)])
            view.shape(ink.caribbeanSand, [(74, 122), (82, 116.6), (91, 116.6), (98, 122)])
            open.fill(ink.stone, face)
            open.within(face).stones(ink.haze, CGRect(x: 48, y: 94, width: 76, height: 36), course: 4.4, block: 6)
            open.context.stroke(wall, with: .color(ink.pale), style: StrokeStyle(lineWidth: 2.6, lineCap: .butt))
            open.fill(ink.pale, ring)
            for index in 0..<14 {
                let angle = Double(index) * .pi / 7
                open.wire(
                    ink.slope, 0.8,
                    [
                        (85.5 + cos(angle) * 13, 108 + sin(angle) * 13),
                        (85.5 + cos(angle) * 18, 108 + sin(angle) * 18),
                    ])
            }
            pen.shape(ink.caribbeanSand, [(68, 131), (76, 121), (95, 121), (103, 131)])
            pen.grove([(110, 129.4, 19), (145, 129.6, 17), (188, 129.6, 16)])
            pen.blossoms(
                ink.caribbeanCoral,
                [(105, 123), (112, 119.6), (116, 125), (141.4, 123.6), (149, 121.4), (185, 123), (191, 121.4)])
            pen.foliage(59, 129.4, 14, 10)
            pen.context.ground(ink)
        }

        private static func tower(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.tower(ink.pale, ink.stone, CGRect(x: 180, y: 30, width: 14, height: 56), taper: 3)
            for (across, level) in [(185.4, 72.0), (188.4, 62.0), (185.6, 52.0), (188.2, 42.0)] {
                pen.box(ink.deep, across, level, 1.8, 2.8)
            }
            pen.rings(ink.haze, [45, 58, 71], CGRect(x: 180, y: 30, width: 14, height: 56), taper: 3)
            pen.shape(ink.stone, [(183, 32), (180.6, 28), (193.4, 28), (191, 32)])
            pen.box(ink.pale, 179.6, 26.4, 14.8, 1.8)
            pen.balusters(ink.ridge, 180, 22, 14, 4.6)
            pen.box(ink.pale, 183.4, 16, 7.2, 10.6)
            for post in [184.8, 186.6, 188.4] { pen.box(ink.ridge, post, 17, 0.8, 9.6) }
            pen.box(ink.ridge, 182.4, 15.2, 9.2, 1.4)
            pen.context.dome(187, base: 15.4, width: 8.4, height: 4.4, ink.stone)
            pen.box(ink.ridge, 186.6, 7.4, 0.9, 4)
        }

        private static func roof(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk, _ eaves: CGRect) {
            let courses = 7, rise = eaves.height / Double(courses)
            for course in 0..<courses {
                let inset = Double(course) * 4.6, level = eaves.maxY - Double(course + 1) * rise
                let left = eaves.minX + inset, width = eaves.width - inset * 2
                pen.box(ink.pale, left, level, width, rise)
                pen.box(ink.stone, left + width * 0.72, level, width * 0.28, rise)
                pen.box(ink.haze, left, level + rise - 0.9, width, 0.9)
            }
        }

        private static func chimney(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk, _ frame: CGRect) {
            let split = frame.minX + frame.width * 0.62
            pen.box(ink.pale, frame.minX, frame.minY, frame.width, frame.height)
            pen.box(ink.stone, split, frame.minY, frame.maxX - split, frame.height)
            pen.box(ink.pale, frame.minX - 1.4, frame.minY - 1, frame.width + 2.8, 2)
            pen.box(ink.haze, frame.minX - 1.4, frame.minY + 1, frame.width + 2.8, 0.9)
            pen.box(ink.pale, frame.minX - 0.6, frame.minY - 3, frame.width + 1.2, 2)
        }

        private static func door(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.shape(ink.pale, [(159, 101), (166, 96.4), (173, 101)])
            pen.box(ink.pale, 160, 101, 12, 22)
            pen.box(ink.ridge, 162.4, 103.4, 7.2, 19.6)
            pen.box(ink.pale, 165.6, 103.4, 0.8, 19.6)
            pen.box(ink.pale, 162.4, 107, 7.2, 0.9)
            for (index, spread) in [0.0, 3.0, 6.4, 10.0].enumerated() {
                let level = 122.4 + Double(index) * 1.8
                pen.box(ink.pale, 159 - spread, level, 14 + spread * 2, 1.2)
                pen.box(ink.slope, 159 - spread, level + 1.2, 14 + spread * 2, 0.8)
            }
        }

        static func longtail(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink)
                .moved(72 + 70 * travel, 64 - 20 * travel, scale: 1.08, turn: -10)
            let beat = NativeCaribbeanPen.flap(travel)
            let lift = -10 - 9 * beat, wave = 1.4 * sin(travel * 9)
            pen.line(ink.stone, 1.4, [(-9, 0.4), (-18, 2.6 + wave), (-29, 2 - wave), (-38, 5 + wave)])
            pen.line(ink.pale, 1.8, [(-9, 0), (-18, 1 + wave), (-30, -1.6 - wave), (-41, 0.4 + wave)])
            pen.wing(
                ink.stone, tips: ink.mid, reach: 0.6,
                NativeCaribbeanWing(front: (6, -1.6), back: (-1, -1), wrist: (13, lift), tip: (8, lift * 1.7)))
            pen.blob(ink.pale, [(-11, 0), (-3, -3), (5, -3), (11, -2.6), (13, -0.4), (6, 2.6), (-2, 2.8)])
            pen.shape(ink.stone, [(-10, 0.6), (3, 2), (10, 1.2), (5, 2.7), (-2, 2.8)])
            pen.shape(ink.accent, [(12.2, -2.2), (18.4, 0.4), (12.6, 1)])
            pen.shape(ink.deep, [(7, -1.8), (12.6, -1.6), (11.4, -0.4), (9, -0.6)])
            let near = NativeCaribbeanWing(
                front: (5, -1.4), back: (-5, 0), wrist: (4, lift * 1.1), tip: (-10, lift * 1.9))
            pen.wing(ink.pale, tips: ink.deep, reach: 0.72, near)
            pen.within(near.path).line(ink.deep, 1.9, [(-1, -0.6), (-3, lift * 0.6), (-6, lift * 1.1)])
        }
    }
#endif
