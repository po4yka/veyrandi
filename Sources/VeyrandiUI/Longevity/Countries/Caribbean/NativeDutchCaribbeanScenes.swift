#if os(iOS)
    import SwiftUI

    enum NativeArubaScene {
        static let hill = NativeCaribbeanPen.layer { pen, ink in
            let hill = Path.caribbeanLand([
                (34, 132), (60, 119), (92, 110), (112, 92), (126, 74), (134, 69), (142, 74), (156, 92), (176, 108),
                (220, 112),
            ])
            pen.fill(ink.slope, hill)
            pen.within(hill).shape(
                ink.mid, [(134, 64), (131, 82), (138, 94), (132, 108), (140, 132), (220, 132), (220, 64)])
        }

        static let lighthouse = NativeCaribbeanPen.layer { pen, ink in
            pen.box(ink.pale, 170, 88, 34, 18)
            pen.box(ink.stone, 192, 88, 12, 18)
            pen.box(ink.ridge, 168.5, 86.4, 37, 2)
            for index in 0..<4 { pen.box(ink.deep, 173 + Double(index) * 8, 93, 3.4, 8) }
            pen.tower(ink.pale, ink.stone, CGRect(x: 180, y: 38, width: 15, height: 50), taper: 2.4)
            for top in [46.0, 60.0, 74.0] { pen.box(ink.deep, 185, top, 2.6, 5) }
            pen.box(ink.ridge, 180, 36, 15, 2.2)
            pen.box(ink.ridge, 180, 32.4, 15, 0.9)
            for post in 0..<5 { pen.box(ink.ridge, 180 + Double(post) * 3.5, 32.4, 0.9, 4) }
            pen.box(ink.pale, 184, 27.6, 7, 8.4)
            pen.box(ink.ridge, 187, 27.6, 1, 8.4)
            pen.context.dome(187.5, base: 27.8, width: 9.4, height: 5.6, ink.roof)
            pen.box(ink.roof, 187, 19.5, 1, 4)
            pen.land(
                ink.caribbeanSand,
                [(84, 132), (112, 122), (140, 118), (158, 108), (180, 103), (204, 104), (220, 100)])
        }

        static let tree = NativeCaribbeanPen.layer { pen, ink in
            let bark = ink.ridge
            pen.blob(
                bark,
                [
                    (136, 131), (134.5, 118), (128, 106), (116, 97), (98, 91), (97, 88.6), (118, 91.5), (133, 100),
                    (141, 113), (144.5, 131),
                ])
            pen.line(bark, 2.2, [(133, 104), (122, 94), (108, 86), (92, 84)])
            for (across, level, width, height) in [
                (66.0, 91.0, 34.0, 7.5), (86.0, 88.0, 44.0, 12.0), (104.0, 83.5, 46.0, 15.0), (121.0, 83.0, 30.0, 14.0),
            ] { pen.oval(ink.leaf, across, level, width, height) }
            for (across, level, width) in [(78.0, 85.0, 22.0), (100.0, 79.0, 26.0), (119.0, 79.0, 14.0)] {
                pen.oval(ink.caribbeanLeaf, across, level, width, 4)
            }
            pen.cactus(162, base: 129, height: 30)
            pen.cactus(208, base: 129, height: 38)
            pen.oval(ink.stone, 184, 130, 30, 15)
            pen.oval(ink.pale, 180, 127, 17, 7)
            pen.oval(ink.stone, 104, 131, 18, 9)
            pen.context.ground(ink)
        }

        static func troupial(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink)
                .moved(64 + 82 * travel, 62 - 18 * travel, scale: 1.05, turn: -9)
            let lift = 3 + 9 * NativeCaribbeanPen.flap(travel)
            pen.shape(ink.ridge, [(-6, -1), (-19, -1.6), (-18, 2.4), (-6, 2.6)])
            pen.oval(ink.accent, -0.5, 0.4, 18, 8.6)
            pen.oval(ink.ridge, 8, -1.6, 8, 7)
            pen.shape(ink.ridge, [(10.6, -3.4), (17, -0.8), (10.6, 0.6)])
            pen.box(ink.pale, 8.6, -3.2, 1.5, 1.5)
            pen.shape(ink.ridge, [(4.5, -1.6), (-5.5, -1), (-12, -1 - lift), (-4, -1.5 - lift * 1.15)])
            pen.shape(ink.pale, [(2.6, -2.2), (-0.6, -2), (-3.4, -1.8 - lift * 0.6), (-0.8, -2 - lift * 0.66)])
        }
    }

    enum NativeBonaireScene {
        static let salt = NativeCaribbeanPen.layer { pen, ink in
            for (left, right, peak, top) in [
                (30.0, 116.0, 73.0, 92.0), (62.0, 172.0, 117.0, 74.0), (108.0, 262.0, 185.0, 43.0),
            ] {
                let pile = Path.polygon([
                    (left, 118), (peak - 5, top + 3), (peak - 1.6, top), (peak + 1.6, top), (peak + 5, top + 3),
                    (right, 118),
                ])
                let drop = 118 - top
                pen.fill(ink.pale, pile)
                pen.within(pile).shape(
                    ink.stone, [(peak + 1, top - 1), (peak + drop * 0.34, 118), (right, 118), (right, top - 1)])
                pen.within(pile).shape(
                    ink.slope, [(peak + 4, top - 1), (peak + drop * 0.86, 118), (right, 118), (right, top - 1)])
            }
        }

        static let shore = NativeCaribbeanPen.layer { pen, ink in
            pen.tower(ink.accent, ink.caribbeanCoral, CGRect(x: 146, y: 64, width: 10, height: 52), taper: 2.2)
            pen.shape(ink.accent, [(148.2, 64), (151, 59), (153.8, 64)])
            for (left, width) in [(166.0, 22.0), (196.0, 22.0)] {
                pen.shape(
                    ink.caribbeanSand,
                    [(left, 118), (left, 105), (left + width / 2, 97), (left + width, 105), (left + width, 118)])
                pen.shape(
                    ink.ridge,
                    [
                        (left - 2, 106.5), (left + width / 2, 97.4), (left + width + 2, 106.5),
                        (left + width + 2, 103.4),
                        (left + width / 2, 94), (left - 2, 103.4),
                    ])
                pen.box(ink.deep, left + width / 2 - 2.2, 109, 4.4, 9)
            }
            pen.shape(ink.ridge, [(34, 120), (44, 116.4), (220, 116.4), (220, 120)])
        }

        static let pans = NativeCaribbeanPen.layer { pen, ink in
            pen.sea(ink.caribbeanRose, top: 118, from: 24)
            pen.shape(ink.pale, [(38, 118), (220, 118), (220, 119.6), (33, 119.6)])
            pen.ripples([(56, 124, 18), (124, 122.6, 22), (166, 126, 16), (196, 123, 14)])
            pen.context.ground(ink)
            standing(pen.moved(100, 127))
            standing(pen.moved(124, 129, scale: 0.84).mirrored())
        }

        private static func standing(_ pen: NativeCaribbeanPen) {
            let coral = pen.ink.caribbeanCoral
            pen.wire(coral, 1, [(-1, -12), (-1.5, 0)])
            pen.wire(coral, 1, [(1.5, -12), (3, -6), (1, 0)])
            pen.blob(coral, [(-9, -13), (-3, -19), (5, -19), (7, -15), (2, -11)])
            pen.line(coral, 2, [(5, -16), (9, -20), (6, -25), (6.6, -30), (10.4, -31)])
            pen.oval(coral, 10.4, -31, 4.6, 3.6)
            pen.shape(pen.ink.deep, [(12, -32), (15.2, -28), (13.4, -27.6), (11.4, -29.6)])
        }

        static func flamingos(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink)
            for (index, start) in [(0.0, 0.0, 1.0), (-28.0, 5.0, 0.86), (-14.0, -14.0, 0.78)].enumerated() {
                let bird = pen.moved(
                    84 + 64 * travel + start.0, 60 - 22 * travel + start.1, scale: start.2, turn: -8)
                let lift = 2 + 9 * NativeCaribbeanPen.flap(travel, phase: Double(index) * 0.5)
                bird.wire(ink.caribbeanCoral, 0.9, [(-7, 0.6), (-19, 1.6)])
                bird.oval(ink.caribbeanCoral, 0, 0, 15, 5.6)
                bird.line(ink.caribbeanCoral, 1.7, [(5, -0.4), (12, 0.6), (18, -0.4)])
                bird.oval(ink.caribbeanCoral, 18.6, -0.4, 4, 3)
                bird.shape(ink.deep, [(20, -1.6), (23.4, 1.4), (20, 1)])
                bird.shape(ink.caribbeanCoral, [(4, -1.4), (-5, -1.4), (-9, -1 - lift), (-3, -1.4 - lift)])
                bird.shape(
                    ink.deep,
                    [(-6.4, -1.4 - lift * 0.6), (-9, -1 - lift), (-3, -1.4 - lift), (-1.4, -1.4 - lift * 0.76)])
            }
        }
    }

    enum NativeCuracaoScene {
        static let houses = NativeCaribbeanPen.layer { pen, ink in
            let row: [(Color, CGRect)] = [
                (ink.caribbeanSand, CGRect(x: 93, y: 72, width: 24, height: 36)),
                (ink.slope, CGRect(x: 118, y: 66, width: 21, height: 42)),
                (ink.caribbeanRose, CGRect(x: 140, y: 58, width: 26, height: 50)),
                (ink.caribbeanMint, CGRect(x: 167, y: 64, width: 21, height: 44)),
            ]
            for (wall, frame) in row { townhouse(pen, frame, wall) }
            townhouse(pen, CGRect(x: 189, y: 50, width: 34, height: 58), ink.accent.mix(with: ink.pale, by: 0.35))
        }

        private static func townhouse(_ pen: NativeCaribbeanPen, _ frame: CGRect, _ wall: Color) {
            let ink = pen.ink, rise = frame.width * 0.82
            pen.shape(
                ink.roof,
                [
                    (frame.minX, frame.minY), (frame.minX + 3, frame.minY - rise * 0.62),
                    (frame.maxX - 3, frame.minY - rise * 0.62), (frame.maxX, frame.minY),
                ])
            pen.fill(ink.pale, gable(frame.insetBy(dx: -0.6, dy: 0), rise + 1.8))
            pen.box(ink.pale, frame.minX - 0.6, frame.minY - 0.4, frame.width + 1.2, 1.6)
            pen.fill(wall, gable(frame.insetBy(dx: 1, dy: 0), rise))
            pen.box(wall, frame.minX, frame.minY + 1, frame.width, frame.height - 1)
            pen.oval(ink.deep, frame.midX, frame.minY - rise * 0.42, 4, 5)
            let columns = Int(frame.width / 7), floors = Int((frame.height - 14) / 13)
            for floor in 0..<floors {
                let top = frame.minY + 3.6 + Double(floor) * 13
                for column in 0..<columns {
                    let step = frame.width / Double(columns), left = frame.minX + step * (Double(column) + 0.5) - 2.1
                    pen.box(ink.pale, left - 0.8, top - 0.8, 5.8, 9)
                    pen.box(ink.deep, left, top, 4.2, 7.4)
                    pen.box(ink.pale, left, top + 3, 4.2, 0.8)
                }
            }
            pen.box(ink.pale, frame.minX, 94.6, frame.width, 1.4)
            pen.context.arches(
                CGRect(x: frame.minX + 1, y: 97.4, width: frame.width - 2, height: 11), count: columns, ink.deep)
        }

        private static func gable(_ frame: CGRect, _ rise: Double) -> Path {
            let base = frame.minY, middle = frame.midX, width = frame.width
            func spot(_ side: Double, _ part: Double, _ lift: Double) -> CGPoint {
                CGPoint(x: middle + side * width * part, y: base - rise * lift)
            }
            return Path { path in
                path.move(to: spot(-1, 0.5, 0))
                path.addQuadCurve(to: spot(-1, 0.3, 0.48), control: spot(-1, 0.3, 0.06))
                path.addLine(to: spot(-1, 0.25, 0.48))
                path.addQuadCurve(to: spot(-1, 0.13, 0.84), control: spot(-1, 0.25, 0.8))
                path.addLine(to: spot(-1, 0.16, 0.84))
                path.addLine(to: spot(0, 0, 1))
                path.addLine(to: spot(1, 0.16, 0.84))
                path.addLine(to: spot(1, 0.13, 0.84))
                path.addQuadCurve(to: spot(1, 0.25, 0.48), control: spot(1, 0.25, 0.8))
                path.addLine(to: spot(1, 0.3, 0.48))
                path.addQuadCurve(to: spot(1, 0.5, 0), control: spot(1, 0.3, 0.06))
                path.closeSubpath()
            }
        }

        static let quay = NativeCaribbeanPen.layer { pen, ink in
            pen.shape(ink.stone, [(84, 116), (88, 108), (220, 108), (220, 116)])
            pen.sea(ink.mid, top: 113, from: 18)
            pen.box(ink.slope, 87, 113, 133, 1.4)
        }

        static let bridge = NativeCaribbeanPen.layer { pen, ink in
            for left in [31.0, 51.0, 71.0] {
                pen.shape(
                    ink.roof, [(left - 1, 112), (left + 13, 112), (left + 11, 118), (left + 1, 118)])
                pen.wire(ink.ridge, 0.9, [(left - 3, 109), (left - 3, 100)])
                pen.line(ink.ridge, 1, [(left - 3, 101), (left + 7, 92.5), (left + 17, 101)])
            }
            pen.wire(ink.ridge, 0.9, [(88, 109), (88, 100)])
            pen.box(ink.ridge, 25, 109, 66, 3.4)
            pen.box(ink.pale, 25, 109, 66, 0.9)
            pen.ripples([(52, 123, 16), (110, 119, 18), (152, 124, 20), (196, 119, 14)])
            pen.context.ground(ink)
        }

        static func ferry(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink).moved(50 + 112 * travel, 127.6)
            pen.shape(ink.accent, [(0, -8), (46, -8), (41, 0), (5, 0)])
            pen.box(ink.pale, 1.4, -5.6, 42.4, 1.2)
            for post in 0..<6 { pen.box(ink.deep, 7 + Double(post) * 5.6, -16, 1, 8) }
            pen.box(ink.pale, 7, -10.4, 29, 2.4)
            pen.shape(ink.roof, [(3, -16), (6, -18.6), (38, -18.6), (41, -16)])
        }
    }
#endif
