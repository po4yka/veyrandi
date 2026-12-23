#if os(iOS)
    import SwiftUI

    enum NativeSintMaartenScene {
        static let hills = NativeCaribbeanPen.layer { pen, ink in
            pen.land(
                ink.slope, [(38, 132), (64, 112), (92, 96), (116, 90), (150, 76), (184, 60), (206, 62), (220, 70)])
            pen.land(ink.mid, [(30, 132), (62, 118), (94, 108), (120, 106), (160, 98), (200, 84), (220, 82)])
            pen.context.palm(112, base: 128, height: 50, lean: -6, ink)
        }

        static let courthouse = NativeCaribbeanPen.layer { pen, ink in
            pen.shape(ink.roof, [(119, 81), (132, 62), (190, 62), (203, 81)])
            pen.shape(ink.caribbeanCoral, [(168, 62), (190, 62), (203, 81), (178, 81)])
            pen.context.wall(CGRect(x: 123, y: 81, width: 76, height: 48), ink)
            pen.box(ink.pale, 120, 80, 82, 2.4)
            pen.box(ink.leaf, 121, 103, 80, 2)
            for left in [128.0, 139.6, 175.4, 187.0] {
                for (top, height) in [(86.0, 13.0), (110.0, 14.0)] {
                    pen.box(ink.leaf, left - 1.6, top, 10, height)
                    pen.box(ink.deep, left + 1, top, 4.8, height)
                }
            }
            pen.shape(ink.pale, [(150, 84), (161, 74), (172, 84)])
            pen.box(ink.pale, 152, 83, 18, 20)
            pen.context.arches(CGRect(x: 153, y: 86, width: 16, height: 15), count: 2, ink.deep)
            pen.context.arches(CGRect(x: 153.6, y: 108, width: 15, height: 21), count: 1, ink.deep)
            pen.box(ink.pale, 152, 50, 18, 13)
            pen.box(ink.stone, 163.6, 50, 6.4, 13)
            pen.oval(ink.deep, 160, 56.4, 6.6, 6.6)
            pen.box(ink.leaf, 150.4, 48.6, 21.2, 1.9)
            pen.box(ink.pale, 154, 35, 14, 14)
            pen.context.arches(CGRect(x: 154.6, y: 37, width: 12.8, height: 11.6), count: 2, ink.deep)
            pen.box(ink.leaf, 152.4, 33.4, 17.2, 1.9)
            pen.context.dome(161, base: 33.6, width: 15, height: 9, ink.roof)
            pen.oval(ink.accent, 161, 21.6, 5, 7)
            for side in [-2.6, 0.0, 2.6] { pen.shape(ink.leaf, [(160, 19), (161 + side, 13.6), (162, 19)]) }
        }

        static let street = NativeCaribbeanPen.layer { pen, ink in
            pen.box(ink.caribbeanSand, 206, 96, 14, 33)
            pen.shape(ink.ridge, [(203.6, 97), (216, 82), (220, 82), (220, 97)])
            pen.box(ink.pale, 210, 102, 6, 8)
            pen.box(ink.deep, 211, 103, 4, 7)
            pen.box(ink.deep, 211, 115, 5, 14)
            pen.shape(ink.stone, [(140, 130), (146, 126), (176, 126), (182, 130)])
            pen.shape(ink.pale, [(148, 126), (151, 123.6), (171, 123.6), (174, 126)])
            pen.bush(134, 131, 14)
            pen.bush(192, 131, 14)
            for across in [74.0, 88.0] {
                pen.box(ink.ridge, across - 1.2, 114, 2.4, 16)
                pen.box(ink.pale, across - 1.7, 112.6, 3.4, 2)
            }
            pen.line(ink.ridge, 0.9, [(74, 117), (81, 120), (88, 117)])
            pen.context.ground(ink)
        }

        static func pelican(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink)
                .moved(64 + 44 * travel, 68 - 30 * travel, scale: 1.05, turn: -5)
            let lift = 6 + 7 * NativeCaribbeanPen.flap(travel)
            pen.blob(ink.slope, [(3, -2), (0, -5 - lift * 0.6), (-7, -5 - lift), (-9, -3 - lift * 0.5), (-5, -1)])
            pen.shape(ink.ridge, [(-9, -2), (-17, -1), (-16, 3), (-8, 3)])
            pen.blob(ink.ridge, [(-11, 0), (-3, -4), (6, -3), (9, 0), (4, 4), (-6, 4)])
            pen.line(ink.pale, 3.4, [(6, -0.6), (10, -2), (9.4, -6), (11, -8.6)])
            pen.oval(ink.pale, 12, -9, 6.6, 5)
            pen.shape(ink.accent, [(13.6, -11), (31, -6.6), (30, -5), (22, -3), (15, -4), (13, -7)])
            pen.shape(ink.pale, [(14, -9.6), (28, -6.4), (14, -8.4)])
            pen.box(ink.deep, 12.4, -10, 1.4, 1.4)
            pen.blob(ink.mid, [(5, -1), (1, -6 - lift * 0.5), (-13, -9 - lift), (-16, -6 - lift * 0.7), (-7, 1)])
            pen.shape(
                ink.deep,
                [(-6, -7.2 - lift * 0.8), (-13, -9.6 - lift), (-16.4, -6 - lift * 0.7), (-11, -4 - lift * 0.4)])
        }
    }
#endif
