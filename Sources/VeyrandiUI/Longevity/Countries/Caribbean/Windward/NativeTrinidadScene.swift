#if os(iOS)
    import SwiftUI

    enum NativeTrinidadScene {
        static let range = NativeCaribbeanPen.layer { pen, ink in
            pen.land(
                ink.haze,
                [(58, 122), (76, 108), (92, 96), (104, 88), (118, 91), (132, 80), (150, 84), (176, 74), (220, 80)])
            let hills = Path.caribbeanLand([
                (50, 124), (70, 114), (88, 105), (104, 100), (120, 102), (140, 94), (170, 96), (220, 90),
            ])
            pen.fill(ink.slope, hills)
            pen.within(hills).shape(
                ink.mid, [(104, 98), (112, 110), (104, 126), (220, 126), (220, 88), (142, 92), (136, 104)])
        }

        static let mangrove = NativeCaribbeanPen.layer { pen, ink in
            pen.shape(ink.caribbeanShade, [(112, 121), (118, 90), (150, 84), (220, 84), (220, 121)])
            for (across, crown) in [(106.0, 96.0), (134.0, 90.0), (164.0, 86.0), (196.0, 84.0)] {
                roots(pen, ink, across, crown)
            }
            for (left, top, width, height) in [
                (150.0, 40.0, 44.0, 30.0), (182.0, 30.0, 46.0, 34.0), (124.0, 54.0, 42.0, 28.0),
            ] {
                pen.canopy(
                    CGRect(x: left, y: top, width: width, height: height), dark: ink.caribbeanShade, body: ink.leaf,
                    light: ink.caribbeanLeaf)
            }
            for (left, top, width, height) in [
                (92.0, 74.0, 34.0, 23.0), (118.0, 68.0, 40.0, 26.0), (148.0, 58.0, 44.0, 32.0),
                (184.0, 52.0, 42.0, 34.0),
            ] {
                pen.canopy(
                    CGRect(x: left, y: top, width: width, height: height), dark: ink.caribbeanShade, body: ink.leaf,
                    light: ink.caribbeanLeaf)
            }
            for (across, level, size, left) in [
                (104.0, 74.0, 0.52, true), (133.0, 60.0, 0.56, false), (142.0, 74.0, 0.5, true),
                (166.0, 44.0, 0.58, true),
                (178.0, 62.0, 0.56, false), (199.0, 38.0, 0.56, false), (206.0, 60.0, 0.6, true),
            ] {
                let perch = pen.moved(across, level, scale: size)
                wader(left ? perch.mirrored() : perch, ink, 7)
            }
        }

        private static func roots(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk, _ across: Double, _ top: Double) {
            let wood = ink.caribbeanWood, lean = across.truncatingRemainder(dividingBy: 4)
            pen.wire(wood, 2, [(across + 0.6, top + 8), (across + 11, top - 6)])
            var props = Path()
            for (reach, spring) in [
                (-17.0, 98.0), (-11.5, 104.0), (-6.0, 110.0), (4.6, 111.0), (9.4, 105.0), (14.0, 100.0),
            ] {
                props.move(to: CGPoint(x: across, y: spring))
                props.addCurve(
                    to: CGPoint(x: across + reach + lean, y: 123),
                    control1: CGPoint(x: across + reach * 0.62, y: spring + 2),
                    control2: CGPoint(x: across + reach * 0.96, y: spring + (123 - spring) * 0.4))
            }
            pen.context.stroke(props, with: .color(wood), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
            pen.shape(
                wood,
                [
                    (across - 1.9, top - 6), (across + 2.1, top - 6), (across + 2.7, 112), (across + 1, 123),
                    (across - 1, 123), (across - 2.7, 112),
                ])
            pen.wire(ink.caribbeanHide, 1, [(across - 0.8, 110), (across - 0.6, top - 5)])
        }

        static let swamp = NativeCaribbeanPen.layer { pen, ink in
            pen.sea(ink.caribbeanLagoon, top: 119.6, from: 16)
            for (left, level, width) in [
                (96.0, 122.0, 22.0), (126.0, 121.6, 24.0), (156.0, 122.2, 24.0), (188.0, 121.8, 26.0),
            ] {
                pen.bar(ink.caribbeanShade, left, level, width, 1.6)
                pen.bar(ink.caribbeanShade, left + 5, level + 3, width - 9, 1.2)
            }
            pen.swell(ink.caribbeanMint, [(34, 123.6, 30), (102, 127.6, 34), (170, 127.4, 36)])
            pen.ripples([(40, 127.4, 12), (146, 126.6, 12), (204, 126.4, 10)])
            for (across, level) in [(88.0, 126.0), (96.0, 127.8), (152.0, 128.0)] {
                pen.oval(ink.leaf, across, level, 7, 2.4)
                pen.oval(ink.caribbeanLeaf, across - 0.8, level - 0.4, 4, 1.1)
            }
            for (across, tall) in [(207.0, 17.0), (211.0, 23.0), (215.0, 19.0), (218.6, 25.0)] {
                pen.shape(ink.caribbeanLeaf, [(across - 1.2, 130), (across - 2.4, 130 - tall), (across + 1.2, 130)])
                pen.shape(ink.leaf, [(across, 130), (across + 3.4, 134 - tall), (across + 2, 130)])
            }
            pen.bar(ink.pale, 60, 126.4, 20, 1)
            wader(pen.moved(70, 116, scale: 1.2), ink, 9)
            pen.context.ground(ink)
        }

        private static func wader(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk, _ legs: Double) {
            let scarlet = ink.roof.mix(with: ink.accent, by: 0.55)
            pen.wire(ink.caribbeanWood, 1.3, [(-2, 2), (-2.8, legs)])
            pen.wire(ink.caribbeanWood, 1.3, [(1.8, 2), (3, legs * 0.6), (2, legs)])
            pen.blob(scarlet, [(-13, 1.8), (-7, -5), (1, -8), (7, -6), (6.4, 0.6), (0, 3.6), (-6, 3.4)])
            pen.blob(ink.roof, [(-12, 1.4), (-6, -3), (1, -4.6), (3, -0.6), (-3, 2)])
            pen.shape(ink.deep, [(-15, 3), (-11, -0.2), (-6.4, 1.8), (-10, 3)])
            pen.line(scarlet, 3.8, [(4.4, -4), (7.6, -6.8), (7, -9.8), (8.4, -12)])
            pen.oval(scarlet, 9.2, -12.6, 6, 5)
            pen.line(ink.deep, 1.4, [(11.4, -12.6), (15.4, -11.2), (18, -8), (19, -4)])
            pen.oval(ink.deep, 9.8, -13.2, 1.3, 1.3)
        }

        static func ibises(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink)
            for (index, spot) in [(0.0, 0.0, 0.8), (-27.0, -9.0, 0.62), (-22.0, 14.0, 0.66)].enumerated() {
                let beat = NativeCaribbeanPen.flap(travel, phase: Double(index) * 0.7)
                let across = 84 + 44 * travel + spot.0, level = 48 - 14 * travel + spot.1 - beat
                flyer(pen.moved(across, level, scale: spot.2, turn: -9), ink, beat)
            }
        }

        private static func flyer(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk, _ beat: Double) {
            let scarlet = ink.roof.mix(with: ink.accent, by: 0.55), lift = -5 - 9 * beat
            pen.wing(
                ink.roof, tips: ink.deep, reach: 0.84,
                NativeCaribbeanWing(front: (8, -1.4), back: (-2, -1), wrist: (14, lift), tip: (6, lift * 1.9 - 2)))
            pen.wire(ink.caribbeanWood, 1.2, [(-7, 1.4), (-15.6, 2.8)])
            pen.shape(scarlet, [(-7, -1.8), (-13.6, -1.4), (-13, 2), (-6, 2.4)])
            pen.blob(scarlet, [(-9, 0), (-1, -3.8), (7, -3.4), (11, -1), (6, 3.4), (-3, 3.4)])
            pen.line(scarlet, 3.4, [(8, -1), (12, -1.4), (15, -2.6)])
            pen.oval(scarlet, 16.4, -3, 5.6, 4.6)
            pen.line(ink.deep, 1.5, [(18.4, -3), (22.8, -1.9), (25.8, 0.8), (27, 4.2)])
            pen.oval(ink.deep, 17, -3.6, 1.3, 1.3)
            pen.wing(
                scarlet, tips: ink.deep, reach: 0.85,
                NativeCaribbeanWing(front: (7, -1.6), back: (-8, 0), wrist: (8, lift * 1.1), tip: (-7, lift * 2 - 2)))
        }
    }
#endif
