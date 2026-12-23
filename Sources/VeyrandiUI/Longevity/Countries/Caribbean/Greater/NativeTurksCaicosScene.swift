#if os(iOS)
    import SwiftUI

    enum NativeTurksCaicosScene {
        static let headland = NativeCaribbeanPen.layer { pen, ink in
            pen.foliage(214, 86, 28, 22)
            pen.foliage(146, 88, 18, 14)
            kitchen(pen, ink)
            lighthouse(pen, ink)
            pen.shape(ink.leaf, [(126, 91), (136, 86), (220, 82.6), (220, 92), (130, 94)])
            pen.shape(ink.caribbeanLeaf, [(140, 86), (220, 82.6), (220, 84.4), (144, 87.4)])
            for post in stride(from: 142.0, to: 220, by: 6) { pen.box(ink.pale, post, 80.4, 1.1, 6) }
            pen.box(ink.pale, 142, 81.4, 78, 1)
            pen.box(ink.pale, 142, 83.6, 78, 0.9)
            let face = Path.polygon([
                (124, 92), (138, 90), (220, 87), (220, 122), (142, 122), (144, 114), (136, 110), (138, 102), (128, 99),
            ])
            pen.fill(ink.caribbeanSand, face)
            let rock = pen.within(face)
            rock.shape(
                ink.accent.mix(with: ink.stone, by: 0.5),
                [(126, 104), (150, 101), (168, 106), (186, 103), (204, 108), (220, 104), (220, 124), (126, 124)])
            for (left, level, width) in [
                (132.0, 94.6, 22.0), (164.0, 96.6, 28.0), (200.0, 94.0, 20.0), (150.0, 111.0, 24.0),
            ] {
                rock.box(ink.pale, left, level, width, 1)
            }
            for across in [156.0, 178.0, 202.0] {
                rock.shape(ink.slope, [(across - 5, 123), (across - 2, 113), (across + 3, 112), (across + 7, 123)])
            }
        }

        static let sea = NativeCaribbeanPen.layer { pen, ink in
            pen.sea(ink.caribbeanLagoon, top: 114, from: 16)
            pen.surf(132, 220, 116, height: 2)
            pen.swell(ink.slope, [(38, 117, 26), (108, 118, 30)])
        }

        static let shore = NativeCaribbeanPen.layer { pen, ink in
            pen.sea(ink.slope, top: 121, from: 19)
            pen.ripples([(40, 124.6, 14), (92, 126, 16), (132, 123.4, 12)])
            pen.swell(ink.mid, [(56, 128, 34), (112, 129, 40)])
            pen.land(ink.caribbeanSand, [(146, 132), (162, 124), (184, 121), (220, 120)])
            head(pen.moved(176, 127.6, scale: 0.78), ink)
            head(pen.moved(202, 128, scale: 1.05), ink)
            pen.boulder([(150, 129.8), (152, 126), (158, 124.4), (164, 126.6), (165, 129.8)])
            pen.context.ground(ink)
        }

        static func whale(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let sea = NativeCaribbeanPen(context: context, ink: ink)
            let foot = 62 + 12 * travel
            let pen = sea.within(.box(0, 0, 220, 123)).moved(foot, 134 - 13 * travel, turn: -60 + 18 * travel)
            pen.shape(ink.ridge, [(14, -7), (10, -13), (20, -9)])
            let body = Path.caribbeanCurve(
                [
                    (-6, 0), (4, -6), (18, -9.4), (34, -9.6), (48, -7), (56, -3), (58.6, 1), (54, 4.4), (44, 8.6),
                    (28, 11),
                    (10, 8), (-4, 4),
                ], closed: true)
            pen.fill(ink.ridge, body)
            let skin = pen.within(body)
            skin.fill(
                ink.pale,
                .caribbeanCurve(
                    [(4, 6), (20, 4.4), (38, 2.6), (54, 2.4), (62, 3), (56, 14), (20, 16)], closed: true))
            for groove in 0..<5 {
                let drop = 4 + Double(groove) * 1.7
                skin.line(ink.stone, 0.8, [(16, drop + 1.6), (32, drop + 0.6), (54, drop - 1)])
            }
            for (across, level) in [(56.0, -1.6), (53.4, -3.4), (50.0, -4.8), (46.4, -6.0), (52.0, 0.4)] {
                pen.oval(ink.mid, across, level, 1.7, 1.5)
            }
            pen.oval(ink.pale, 41.6, 1, 2.2, 1.8)
            pen.oval(ink.deep, 41.8, 1, 1.2, 1.2)
            let wave = 3 * sin(travel * 5 * .pi)
            pen.shape(
                ink.stone,
                [
                    (33, 4), (28, 13 + wave * 0.4), (21, 21 + wave), (15, 25 + wave), (16, 20 + wave), (21, 12),
                    (26, 4),
                ])
            pen.wire(ink.mid, 0.8, [(29, 6), (24, 14 + wave * 0.4), (17, 22 + wave)])
            splash(sea, ink, foot: foot + 6, grow: travel)
        }

        private static func splash(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk, foot: Double, grow: Double) {
            pen.surf(foot - 20 - 5 * grow, foot + 20 + 5 * grow, 122, height: 3 + 2 * grow)
            for (side, rise, size) in [
                (-22.0, 9.0, 2.4), (-17.0, 14.0, 2.0), (-26.0, 5.0, 1.6), (22.0, 8.0, 2.2), (27.0, 5.0, 1.7),
                (18.0, 12.0, 1.6),
            ] {
                pen.oval(ink.haze, foot + side * (0.8 + 0.3 * grow), 120 - rise * grow, size, size)
            }
        }

        private static func lighthouse(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.tower(ink.pale, ink.stone, CGRect(x: 177, y: 32, width: 18, height: 52), taper: 3.4)
            pen.rings(
                ink.haze, [43, 53, 63, 73], CGRect(x: 177, y: 32, width: 18, height: 52), taper: 3.4)
            for (across, level) in [(184.6, 46.4), (184.6, 57.0), (184.6, 67.0)] {
                pen.box(ink.deep, across, level, 2.6, 4)
            }
            pen.box(ink.ridge, 183.6, 75.6, 4.6, 8.4)
            pen.shape(ink.pale, [(174, 84), (177, 78), (195, 78), (198, 84)])
            pen.box(ink.ridge, 183.8, 77, 4.4, 7)
            pen.shape(ink.stone, [(181, 33.6), (178, 29), (194, 29), (191, 33.6)])
            pen.box(ink.pale, 177, 27.4, 18, 1.8)
            pen.balusters(ink.pale, 177.4, 22.8, 17.2, 4.8)
            pen.box(ink.haze, 181.4, 16.4, 9.2, 11)
            for post in [183.2, 185.6, 188.0] { pen.box(ink.ridge, post, 17.4, 0.9, 9.6) }
            pen.box(ink.pale, 180.2, 15.2, 11.6, 1.8)
            pen.context.dome(186, base: 15.6, width: 11, height: 5.4, ink.pale)
            pen.oval(ink.stone, 186, 9.4, 2.6, 2.6)
        }

        private static func kitchen(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.box(ink.pale, 151, 62, 6, 25)
            pen.box(ink.stone, 155, 62, 2, 25)
            pen.box(ink.pale, 150, 60.6, 8, 1.8)
            pen.box(ink.pale, 154, 72, 21, 15)
            pen.shape(ink.stone, [(175, 87), (175, 72), (168, 66), (168, 87)])
            pen.shape(ink.leaf, [(152.4, 72.6), (157, 64.4), (170, 64.4), (176.4, 72.6)])
            for rib in stride(from: 157.0, to: 174, by: 2.8) {
                pen.wire(ink.caribbeanShade, 0.8, [(rib * 0.72 + 45.6, 65), (rib, 72)])
            }
            pen.box(ink.deep, 158, 75.6, 5, 5)
            pen.shape(ink.leaf, [(157, 75.6), (164, 75.6), (165, 78), (156, 78)])
            pen.box(ink.leaf, 168, 76, 4.4, 11)
        }

        private static func head(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            let body = Path.caribbeanCurve(
                [(-11, 0), (-14, -9), (-10, -19), (0, -22), (10, -19), (14, -9), (11, 0)], closed: true)
            pen.fill(ink.leaf, body)
            let skin = pen.within(body)
            skin.shape(ink.caribbeanShade, [(4, -26), (7, -11), (4, 4), (18, 4), (18, -26)])
            for (top, waist) in [(-6.0, -11.0), (-2.4, -4.4), (2.4, 3.6), (6.0, 10.0)] {
                skin.line(ink.caribbeanLeaf, 1.1, [(top, -21), (waist, -10), (top * 0.9, 1)])
                for level in [-16.0, -11.0, -6.0] {
                    skin.box(ink.pale, waist * (1 - abs(level + 10) * 0.03) - 0.9, level, 1.8, 0.9)
                }
            }
            pen.shape(ink.caribbeanCoral, [(-6, -20), (-5.4, -31), (5.4, -31), (6, -20)])
            pen.shape(ink.roof, [(1, -20.4), (1.4, -31), (5.4, -31), (6, -20)])
            pen.oval(ink.caribbeanCoral, 0, -31, 10.8, 5.4)
            pen.blossoms(ink.caribbeanRose, [(-3, -32.4), (1, -33.6), (4, -31.6)], size: 1.9)
        }
    }
#endif
