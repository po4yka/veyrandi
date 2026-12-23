#if os(iOS)
    import SwiftUI

    enum NativeGeorgiaScene {
        static let mountain: NativeCountryDrawing = { context, ink in
            let pen = NativeLandmarkPen(context: context)
            let dim = ink.pale.mix(with: ink.mid, by: 0.24)
            pen.shape(
                ink.slope,
                [
                    (16, 132), (40, 104), (52, 98), (66, 80), (76, 76), (92, 50), (100, 46), (112, 22), (119, 13),
                    (126, 11), (133, 16), (142, 30), (152, 37), (166, 58), (182, 70), (200, 90), (220, 100), (220, 132),
                ])
            pen.shape(
                ink.mid,
                [
                    (126, 11), (133, 16), (142, 30), (152, 37), (166, 58), (182, 70), (200, 90), (220, 100), (220, 132),
                    (112, 132), (124, 104), (118, 86), (130, 62), (124, 40),
                ])
            pen.shape(
                ink.pale,
                [
                    (76, 76), (92, 50), (100, 46), (112, 22), (119, 13), (126, 11), (124, 40), (130, 62), (122, 56),
                    (117, 68), (110, 58), (103, 73), (97, 64), (88, 78), (83, 70),
                ])
            pen.shape(
                dim,
                [
                    (126, 11), (133, 16), (142, 30), (152, 37), (166, 58), (174, 64), (163, 63), (156, 56), (150, 66),
                    (138, 64), (130, 62), (124, 40),
                ])
            pen.shape(dim, [(100, 46), (112, 22), (110, 38), (104, 52), (96, 60)])
            pen.shape(ink.stone, [(52, 98), (66, 80), (76, 76), (70, 92), (60, 104), (46, 112)])
            pen.shape(ink.mid, [(83, 86), (94, 80), (90, 98), (76, 116), (70, 108)])
            pen.shape(ink.ridge, [(146, 78), (156, 70), (162, 84), (152, 98), (142, 96)])
        }

        static let fortress: NativeCountryDrawing = { context, ink in
            let pen = NativeLandmarkPen(context: context)
            let sand = ink.accent.mix(with: ink.pale, by: 0.62), dusk = ink.accent.mix(with: ink.mid, by: 0.52)
            church(pen, ink)
            pen.shaded(.box(192, 66, 30, 22), sand, dusk, from: 212)
            pen.shaded(.box(148, 68, 46, 22), sand, dusk, from: 188)
            pen.shape(sand, [(126, 92), (126, 79), (150, 71), (150, 92)])
            for index in 0..<5 { pen.box(sand, 127 + Double(index) * 4.6, 76.6 - Double(index) * 1.6, 2.7, 4) }
            for index in 0..<8 { pen.box(sand, 157 + Double(index) * 4.6, 65.4, 2.7, 3) }
            for index in 0..<3 { pen.box(dusk, 211 + Double(index) * 4.4, 63.4, 2.6, 3) }
            pen.boxes(dusk, [[130, 84, 7, 1], [158, 76, 8, 1], [170, 81, 9, 1], [178, 73, 6, 1], [160, 84, 6, 1]])
            for (left, top, width) in [(143.0, 58.0, 12.0), (196.0, 54.0, 14.0)] {
                pen.shaded(.box(left, top, width, 36), sand, dusk, from: left + width * 0.6)
                pen.box(sand, left - 1, top - 1, width + 2, 2.2)
                for step in 0..<3 { pen.box(sand, left - 1 + Double(step) * (width - 1) / 2, top - 4, 3, 3.4) }
                pen.arch(ink.deep, left + 3.4, top + 7, 2.2, 6)
            }
            pen.curve(
                ink.ridge,
                [
                    (58, 134), (84, 119), (106, 102), (124, 89), (144, 87), (166, 85), (190, 87), (214, 84), (240, 90),
                    (240, 134),
                ])
            pen.shape(ink.mid, [(108, 101), (124, 89), (136, 88), (130, 97), (134, 106), (118, 112), (104, 112)])
            pen.shape(ink.mid, [(152, 87), (170, 85.6), (166, 93), (158, 97)])
            pen.shape(ink.deep, [(136, 92), (146, 94), (144, 104), (134, 106), (130, 98)])
            for (center, base, height) in [(140.0, 92.0, 9.0), (188.0, 91.0, 11.0)] {
                pen.foliage(center, base, height, ink)
            }
        }

        private static func church(_ pen: NativeLandmarkPen, _ ink: NativeCountryInk) {
            pen.shaded(.box(162, 56, 28, 14), ink.pale, ink.stone, from: 182)
            pen.shape(ink.roof, [(160.4, 56.6), (165, 51.6), (187, 51.6), (191.6, 56.6)])
            pen.shaded(
                .polygon([(169, 70), (169, 53), (175.6, 47.4), (182, 53), (182, 70)]), ink.pale, ink.stone, from: 178)
            pen.line(ink.roof, 1.5, [(168, 53.6), (175.6, 47), (183, 53.6)])
            pen.arch(ink.deep, 174.4, 55, 2.4, 7)
            pen.shaded(.box(170.6, 34.6, 10, 13), ink.pale, ink.stone, from: 177)
            for left in [171.8, 174.7, 177.7] { pen.arch(ink.deep, left, 37, 1.6, 8) }
            pen.box(ink.haze, 169.6, 33.6, 12, 1.8)
            pen.shaded(
                .polygon([(169, 34), (175.6, 20), (182.2, 34)]), ink.roof, ink.roof.mix(with: ink.deep, by: 0.3),
                from: 176.6)
            pen.boxes(ink.accent, [[175.2, 15.6, 0.8, 5], [173.9, 17.2, 3.4, 0.8]])
        }

        static let town: NativeCountryDrawing = { context, ink in
            let pen = NativeLandmarkPen(context: context)
            for (center, height) in [(74.0, 15.0), (81.0, 21.0), (158.0, 42.0), (186.0, 40.0)] {
                pen.cypress(center, 130, height, ink)
            }
            let rose = ink.roof.mix(with: ink.pale, by: 0.5), brick = ink.roof.mix(with: ink.pale, by: 0.24)
            house(pen, ink, rose, CGRect(x: 118, y: 100, width: 36, height: 31))
            house(pen, ink, ink.haze, CGRect(x: 160, y: 89, width: 24, height: 42))
            house(pen, ink, ink.accent.mix(with: ink.pale, by: 0.6), CGRect(x: 190, y: 98, width: 34, height: 33))
            let shade = ink.roof.mix(with: ink.deep, by: 0.26)
            for (center, width) in [(95.0, 15.0), (124.0, 13.0), (109.0, 20.0)] {
                pen.dome(center, 123, CGSize(width: width, height: width * 0.56), brick, shade)
                pen.box(shade, center - 1.6, 120.4 - width * 0.56, 3.2, 3)
                pen.oval(brick, center - 2, 118.6 - width * 0.56, 4, 3)
            }
            pen.shaded(.box(86, 122, 46, 9), brick, shade, from: 122)
            for index in 0..<6 { pen.arch(ink.deep, 89 + Double(index) * 7, 124.4, 3.4, 5) }
            context.ground(ink)
        }

        private static func house(_ pen: NativeLandmarkPen, _ ink: NativeCountryInk, _ wall: Color, _ frame: CGRect) {
            let left = frame.minX, top = frame.minY, width = frame.width, dusk = wall.mix(with: ink.deep, by: 0.2)
            pen.shaded(Path(frame), wall, dusk, from: left + width * 0.8)
            pen.shaded(
                .polygon([
                    (left - 3.4, top + 0.6), (left + 4, top - 7.4), (left + width - 4, top - 7.4),
                    (left + width + 3.4, top + 0.6),
                ]), ink.roof, ink.roof.mix(with: ink.deep, by: 0.24), from: left + width * 0.8)
            pen.box(ink.deep, left + 5, top - 10.6, 2.6, 5)
            let bays = Int(width / 7), floors = Int((frame.height - 9) / 11), step = (width + 2) / Double(bays)
            for floor in 0..<floors {
                let base = top + 12.4 + Double(floor) * 11.4
                pen.box(ink.deep, left - 1, base - 11, width + 2, 11)
                for bay in 0..<bays {
                    let start = left - 1 + Double(bay) * step
                    pen.box(wall, start + step * 0.34, base - 7.4, step * 0.32, 5)
                    pen.shape(
                        ink.pale, [(start, base - 11), (start + step * 0.44, base - 11), (start, base - 7.6)])
                    pen.shape(
                        ink.pale,
                        [(start + step, base - 11), (start + step * 0.56, base - 11), (start + step, base - 7.6)])
                    pen.box(ink.pale, start, base - 11, 1, 11)
                }
                pen.box(ink.pale, left + width, base - 11, 1, 11)
                pen.boxes(
                    ink.pale, [[left - 1.6, base - 11.6, width + 3.2, 1.5], [left - 1.6, base - 3.8, width + 3.2, 3]])
                for slit in 0..<Int(width / 2.6) {
                    pen.box(ink.mid, left + 0.4 + Double(slit) * 2.6, base - 3, 0.8, 1.6)
                }
                pen.box(ink.ridge, left - 2.2, base - 0.8, width + 4.4, 1.5)
            }
            for door in 0..<max(bays / 2, 1) {
                pen.arch(ink.deep, left + 4 + Double(door) * 11, frame.maxY - 7.4, 4.4, 7)
            }
        }

        static func cable(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeLandmarkPen(context: context)
            func rope(_ part: Double) -> (Double, Double) { (34 + 109 * part, 97 - 35 * part + 26 * part * (1 - part)) }
            pen.shape(ink.ridge, [(32, 97), (36, 97), (39, 130), (29, 130)])
            pen.boxes(ink.deep, [[29.6, 95, 9, 2.4], [30.6, 108, 6.8, 1], [30, 118, 8, 1]])
            for drop in [0.0, 2.2] {
                pen.line(ink.ridge, 0.8, (0...16).map { (rope(Double($0) / 16).0, rope(Double($0) / 16).1 + drop) })
            }
            let place = rope(0.12 + 0.6 * travel)
            let cabin = pen.moved(place.0, place.1, turn: 5 * sin(travel * 15) * (1.15 - travel))
            cabin.boxes(ink.deep, [[-3.4, -1.4, 6.8, 1.8], [-0.6, 0, 1.2, 5.4]])
            cabin.shape(ink.deep, [(-6.6, 6.4), (-5, 4.8), (5, 4.8), (6.6, 6.4)])
            cabin.curve(ink.accent, [(-7.6, 6.4), (7.6, 6.4), (8.4, 12), (6, 17), (-6, 17), (-8.4, 12)])
            cabin.shape(ink.haze, [(-6.2, 7.8), (-2.8, 7.8), (-2.8, 12), (-7, 12)])
            cabin.shape(ink.haze, [(6.2, 7.8), (2.8, 7.8), (2.8, 12), (7, 12)])
            cabin.boxes(ink.haze, [[-1.8, 7.8, 3.6, 4.2]])
            cabin.boxes(ink.roof, [[-7.6, 13.2, 15.2, 1.2]])
            cabin.box(ink.deep, -5, 16.6, 10, 1)
        }
    }
#endif
