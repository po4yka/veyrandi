#if os(iOS)
    import SwiftUI

    enum NativeBahamasScene {
        static let lighthouse = NativeCaribbeanPen.layer { pen, ink in
            pen.grove([(150, 108, 30), (176, 107, 26), (212, 107, 34)])
            let frame = CGRect(x: 174, y: 34, width: 24, height: 74)
            let outline = Path.polygon([(174, 108), (178.4, 34), (193.6, 34), (198, 108)])
            pen.tower(ink.pale, ink.stone, frame, taper: 4.4)
            let bands = pen.within(outline)
            for band in 0..<5 {
                let top = 40 + Double(band) * 14.4
                bands.box(ink.roof, 172, top, 28, 7.2)
                bands.box(ink.roof.mix(with: ink.deep, by: 0.25), 187.9, top, 14, 7.2)
            }
            for (across, level) in [(184.0, 49.0), (184.0, 63.4), (184.0, 77.8)] {
                pen.box(ink.deep, across, level, 3.2, 3.8)
                pen.box(ink.pale, across - 0.6, level + 3.8, 4.4, 0.9)
            }
            pen.box(ink.pale, 182.4, 97.6, 6.6, 10.4)
            pen.box(ink.deep, 183.6, 99, 4.2, 9)
            pen.shape(ink.ridge, [(178, 35), (175, 30.4), (197, 30.4), (194, 35)])
            pen.box(ink.pale, 174, 28.8, 24, 1.8)
            pen.balusters(ink.ridge, 174.6, 23.6, 22.8, 5.4)
            pen.box(ink.pale, 180.4, 15.4, 11.2, 13.4)
            for post in [180.4, 183.2, 186.0, 188.8, 190.8] { pen.box(ink.mid, post, 15.4, 0.9, 13.4) }
            pen.box(ink.mid, 180.4, 21.6, 11.2, 0.8)
            pen.box(ink.ridge, 179, 14.2, 14, 1.8)
            pen.context.dome(186, base: 14.4, width: 12.4, height: 5.4, ink.mid)
            pen.oval(ink.mid, 186, 8.2, 2.6, 2.6)
        }

        static let cottages = NativeCaribbeanPen.layer { pen, ink in
            pen.coconut(122, base: 110, height: 58, lean: -11)
            pen.coconut(212, base: 110, height: 52, lean: 5)
            pen.land(ink.caribbeanSand, [(88, 132), (104, 116), (122, 110.4), (150, 108), (220, 107.4)])
            pen.land(ink.leaf, [(118, 111.6), (130, 108.2), (160, 106.6), (220, 106.2)])
            pen.land(ink.caribbeanSand, [(96, 132), (108, 116), (132, 110.6), (220, 109.4)])
            pen.box(ink.pale, 156, 74, 5, 10)
            pen.box(ink.haze, 159, 74, 2, 10)
            pen.box(ink.caribbeanRose, 128, 88, 42, 21.4)
            pen.box(ink.roof.mix(with: ink.pale, by: 0.3), 158, 88, 12, 21.4)
            pen.shape(ink.pale, [(124, 89), (136, 77), (160, 77), (174, 89)])
            pen.shape(ink.haze, [(160, 77), (174, 89), (160.6, 89), (156, 77)])
            for course in [80.0, 83.0, 86.0] { pen.box(ink.stone, 137 - (course - 77), course, 20, 0.7) }
            pen.box(ink.pale, 124, 88.4, 50, 1.5)
            pen.box(ink.haze, 124, 89.9, 50, 0.8)
            pen.casement(CGRect(x: 133, y: 94, width: 5.4, height: 8), shutter: ink.pale)
            pen.casement(CGRect(x: 161.4, y: 94, width: 5, height: 8), shutter: ink.pale)
            pen.box(ink.pale, 145, 92.6, 8.4, 16.8)
            pen.box(ink.leaf, 146.4, 94, 5.6, 15.4)
            pen.box(ink.caribbeanShade, 148.8, 94, 0.8, 15.4)
            pen.box(ink.pale, 143.4, 108.4, 11.6, 1.6)
            pen.foliage(131, 110.4, 10, 7)
            pen.foliage(160, 110, 10, 7)
            pen.blossoms(ink.caribbeanCoral, [(129, 106), (133, 107.4), (158, 106), (162, 107)], size: 1.7)
        }

        static let harbour = NativeCaribbeanPen.layer { pen, ink in
            pen.sea(ink.caribbeanLagoon, top: 114, from: 16)
            pen.surf(98, 220, 115, height: 1.4)
            pen.swell(ink.caribbeanMint, [(38, 118, 30), (92, 119.6, 34), (120, 126, 30), (44, 127, 32)])
            pen.ripples([(34, 121, 12), (86, 124.4, 10), (142, 121, 12), (108, 117.4, 10)])
            dinghy(pen, ink)
            pen.box(ink.ridge, 178, 111.4, 42, 2.4)
            for plank in stride(from: 180.0, to: 220, by: 4) { pen.box(ink.mid, plank, 111.4, 0.8, 2.4) }
            for post in [180.0, 194.0, 208.0] {
                pen.box(ink.ridge, post, 107, 2.6, 22)
                pen.box(ink.mid, post + 1.6, 107, 1, 22)
                pen.surf(post - 2.4, post + 5, 123, height: 1)
            }
            pen.context.ground(ink)
        }

        static func pig(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let sea = NativeCaribbeanPen(context: context, ink: ink)
                .moved(48 + 38 * travel, 117 + 0.6 * sin(travel * 6 * .pi))
            let wet = ink.caribbeanRose.mix(with: ink.caribbeanLagoon, by: 0.55)
            sea.surf(-32 - 8 * travel, -14, 2.4, height: 1.4)
            for (hip, phase) in [(-13.0, 0.0), (-9.0, 2.6), (8.0, 1.4), (12.0, 4.0)] {
                let swing = 4.4 * sin(travel * 14 * .pi + phase)
                sea.wire(wet, 3, [(hip, 2), (hip + swing * 0.4, 6), (hip + swing, 9.6)])
            }
            let below = sea.within(.box(-40, 0, 90, 14))
            below.blob(wet, [(-20, 0), (-14, 6), (0, 7.4), (13, 5.6), (18, 0), (0, -3)])
            let pen = sea.within(.box(-50, -40, 110, 40.6))
            pen.line(ink.caribbeanCoral, 1.3, [(-19, -5), (-23, -8), (-21.6, -11), (-19.4, -9), (-22.4, -7)])
            let back = Path.caribbeanCurve(
                [(-20.6, 1), (-18.6, -6), (-10, -10.4), (2, -10.6), (12, -9), (18, -2), (14, 6), (-14, 6)], closed: true
            )
            pen.fill(ink.caribbeanRose, back)
            pen.within(back).blob(ink.caribbeanCoral, [(-14, -10), (-7, -11), (-3, -7), (-7, -3.4), (-13, -4)])
            pen.within(back).shape(
                ink.roof.mix(with: ink.pale, by: 0.35), [(-22, -2), (18, -3), (18, 6), (-22, 6)])
            head(pen, ink)
            sea.surf(-22, 33, 1.2, height: 1.3)
        }

        private static func head(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.shape(ink.roof, [(14.6, -15), (12.4, -22.6), (19.4, -17.6)])
            pen.blob(
                ink.caribbeanRose,
                [(8, -2), (9, -11), (14, -16.6), (20, -17), (25.4, -13.4), (29.6, -10.6), (30, -6), (24, -3), (16, 0)])
            pen.shape(
                ink.roof.mix(with: ink.pale, by: 0.35), [(14, -2.6), (24, -4.6), (29.6, -5.6), (24, -2.6), (16, 0.6)])
            pen.shape(ink.caribbeanCoral, [(18, -16.4), (19.6, -23.4), (24, -15.6), (21.4, -13.4)])
            pen.bar(ink.caribbeanCoral, 28, -12, 4.4, 7)
            pen.oval(ink.ridge, 30.4, -9.8, 1.2, 1.5)
            pen.oval(ink.ridge, 30.4, -7.2, 1.2, 1.5)
            pen.oval(ink.deep, 22.8, -11.6, 1.9, 2.1)
            pen.oval(ink.pale, 23.2, -12.1, 0.8, 0.8)
            pen.line(ink.roof, 0.9, [(20.6, -5.4), (24.6, -5), (28, -6)])
        }

        private static func dinghy(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.shape(ink.pale, [(144, 116), (174, 115), (170, 123), (150, 123)])
            pen.shape(ink.accent, [(145, 118), (173, 117), (172, 119), (146.4, 120)])
            pen.shape(ink.ridge, [(146, 116), (172, 115.1), (170, 113.6), (150, 114.4)])
            pen.box(ink.caribbeanSand, 154, 113.8, 3, 1.6)
            pen.box(ink.caribbeanSand, 163, 113.6, 3, 1.6)
            pen.surf(147, 173, 123.2, height: 1.2)
        }
    }
#endif
