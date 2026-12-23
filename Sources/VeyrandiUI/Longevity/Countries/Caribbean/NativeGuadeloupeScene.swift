#if os(iOS)
    import SwiftUI

    enum NativeGuadeloupeScene {
        static let volcano = NativeCaribbeanPen.layer { pen, ink in
            let peak = Path.caribbeanLand([
                (58, 131), (76, 116), (92, 98), (104, 80), (112, 70), (118, 71), (124, 67), (131, 72), (141, 86),
                (154, 100),
                (172, 110), (220, 114),
            ])
            pen.fill(ink.slope, peak)
            let face = pen.within(peak)
            face.shape(ink.mid, [(122, 60), (126, 80), (118, 92), (132, 106), (126, 132), (220, 132), (220, 60)])
            face.shape(ink.stone, [(104, 82), (111, 68), (115, 74), (108, 90), (98, 100)])
            face.shape(ink.ridge, [(133, 74), (142, 90), (140, 104), (150, 112), (152, 100), (142, 84)])
            face.shape(ink.stone, [(113, 69), (119, 72), (124, 67), (127, 71), (120, 76)])
            for (across, level, size) in [
                (119.0, 63.0, 9.0), (113.6, 58.4, 12.0), (106.0, 53.0, 15.0), (96.4, 50.0, 11.0),
            ] {
                pen.oval(ink.haze, across, level, size, size * 0.7)
                pen.oval(ink.pale, across - size * 0.1, level - size * 0.12, size * 0.6, size * 0.3)
            }
            pen.land(ink.leaf, [(66, 131), (84, 120), (104, 110), (126, 106), (150, 109), (220, 106)])
            pen.grove([(82, 122, 20), (98, 115, 22), (118, 111, 24), (142, 111, 24)])
        }

        static let mill = NativeCaribbeanPen.layer { pen, ink in
            pen.wire(ink.ridge, 1.6, [(188, 66), (213, 116)])
            pen.wire(ink.ridge, 1.2, [(192, 100), (206, 102)])
            let body = Path.polygon([(162, 119), (168, 66), (192, 66), (198, 119)])
            pen.fill(ink.pale, body)
            let wall = pen.within(body)
            wall.shape(ink.stone, [(183, 60), (184, 120), (200, 120), (200, 60)])
            wall.stones(ink.haze, CGRect(x: 163, y: 72, width: 21, height: 44), course: 4.4, block: 5.6)
            wall.stones(ink.slope, CGRect(x: 185, y: 72, width: 13, height: 44), course: 4.4, block: 5.6)
            pen.box(ink.pale, 184.6, 80, 6, 7.4)
            pen.box(ink.deep, 185.6, 81, 4, 5.4)
            cap(pen, ink)
            porch(pen, ink)
            sails(pen.moved(174, 60, turn: 24), ink)
        }

        static let field = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.caribbeanLeaf, [(96, 132), (124, 123), (156, 119), (190, 117.4), (220, 117)])
            pen.land(ink.caribbeanSand, [(60, 132), (90, 127), (140, 125.6), (220, 124.6)])
            for (index, across) in stride(from: 62.0, to: 118, by: 6.2).enumerated() {
                cane(pen, ink, across: across, height: 27 + Double((index * 5) % 7) * 1.7)
            }
            for (across, height) in [(208.0, 32.0), (214.0, 38.0), (219.0, 30.0)] {
                cane(pen, ink, across: across, height: height)
            }
            pen.context.ground(ink)
        }

        private static func cap(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            let cone = Path.polygon([(163, 68), (178, 40), (181, 40), (197, 68)])
            pen.fill(ink.roof, cone)
            let shingles = pen.within(cone)
            shingles.shape(ink.roof.mix(with: ink.deep, by: 0.22), [(180, 38), (186, 70), (200, 70), (200, 38)])
            for row in 0..<6 {
                let level = 45 + Double(row) * 4.2
                shingles.box(ink.caribbeanCoral, 160, level, 40, 0.8)
                for joint in stride(from: 164 + Double(row % 2) * 2, to: 197, by: 4) {
                    shingles.box(ink.caribbeanCoral, joint, level, 0.8, 4.2)
                }
            }
            pen.box(ink.pale, 162, 67.4, 36, 1.7)
            pen.oval(ink.ridge, 179.5, 39.4, 3.4, 3.4)
        }

        private static func porch(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.box(ink.pale, 168, 102, 15, 17.4)
            pen.box(ink.stone, 180, 102, 3, 17.4)
            pen.shape(ink.roof, [(165.6, 102.6), (175.5, 95), (185.4, 102.6)])
            pen.arch(ink.deep, 171, 105, 7.4, 14.4)
            pen.box(ink.accent, 174.4, 108, 0.9, 11.4)
            pen.box(ink.pale, 166, 118.4, 19, 1.6)
        }

        private static func sails(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            for quarter in 0..<4 {
                let arm = pen.moved(0, 0, turn: Double(quarter) * 90)
                arm.box(ink.ridge, -1, -43, 2, 43)
                arm.box(ink.ridge, 7, -42, 1, 31)
                arm.box(ink.mid, 3.6, -42, 0.8, 31)
                for rung in stride(from: -42.0, through: -11, by: 5.16) { arm.box(ink.ridge, -1, rung, 9, 1) }
            }
            pen.oval(ink.accent, 0, 0, 6.4, 6.4)
            pen.oval(ink.ridge, 0, 0, 2.6, 2.6)
        }

        private static func cane(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk, across: Double, height: Double) {
            let base = 130.0, top = base - height
            for (offset, lean) in [(0.0, 1.0), (2.6, -0.6)] {
                pen.wire(ink.caribbeanMint, 1.6, [(across + offset, base), (across + offset + lean, top + 7)])
                for joint in stride(from: top + 11, to: base, by: 5) {
                    pen.box(ink.leaf, across + offset - 0.8, joint, 1.8, 0.9)
                }
            }
            for (side, rise, drop) in [(-9.0, -3.0, 6.0), (8.0, -4.0, 3.0), (-5.0, -8.0, -4.0), (6.0, -7.0, -7.0)] {
                var leaf = Path()
                let root = CGPoint(x: across + 1, y: top + 9), tip = CGPoint(x: across + side, y: top + drop)
                leaf.move(to: root)
                leaf.addQuadCurve(to: tip, control: CGPoint(x: across + side * 0.4, y: top + rise))
                leaf.addQuadCurve(to: root, control: CGPoint(x: across + side * 0.3, y: top + rise + 4))
                pen.fill(side < 0 ? ink.leaf : ink.caribbeanLeaf, leaf)
            }
        }

        static func cart(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink).moved(44 + 48 * travel, 129.4)
            let walk = travel * 9 * .pi, load = pen.moved(0, 0.35 * sin(travel * 18 * .pi))
            ox(pen.moved(38.6, -1.4), walk + 1.2, coat: ink.caribbeanHide, shade: ink.caribbeanWood)
            load.wire(ink.ridge, 1.8, [(-14, -9.4), (30, -12.6)])
            var ends = Path()
            for (row, count) in [(0, 5), (1, 4), (2, 3)] {
                let level = -13.4 - Double(row) * 3.4, color = row == 1 ? ink.caribbeanSand : ink.caribbeanMint
                load.bar(color, -17 + Double(row) * 1.6, level - 2.6, 34 - Double(row) * 2, 3)
                load.boxes(
                    ink.leaf, (0..<count).map { -11 + Double($0) * 6.2 + Double(row) * 2 },
                    CGRect(x: 0, y: level - 2.6, width: 0.9, height: 3))
                ends.addEllipse(in: CGRect(x: -17.7 + Double(row) * 1.6, y: level - 2.5, width: 2.6, height: 2.8))
            }
            load.fill(ink.caribbeanSand, ends)
            load.boxes(ink.accent, [-11, 0, 11], CGRect(x: 0, y: -24.4, width: 1.5, height: 15))
            load.box(ink.accent, -15, -12.4, 30, 3.2)
            load.box(ink.caribbeanCoral, -15, -10.2, 30, 1)
            pen.wheel(ink.deep, 0, -7.6, radius: 7, turn: travel * 9.6)
            ox(pen.moved(41, 0), walk, coat: ink.caribbeanSand, shade: ink.caribbeanHide)
            pen.oval(ink.deep, 59.4, -15.4, 1.3, 1.3)
            pen.line(ink.accent, 2, [(52, -20), (54, -21.4), (57, -20.4)])
        }

        private static func ox(_ pen: NativeCaribbeanPen, _ walk: Double, coat: Color, shade: Color) {
            let hoof = pen.ink.deep
            pen.leg(shade, hoof: hoof, hip: (-7, -8), reach: 2.6, phase: walk + 2.6)
            pen.leg(shade, hoof: hoof, hip: (8, -8), reach: 2.6, phase: walk + 4.2)
            pen.line(shade, 1.3, [(-12.8, -14.6), (-14.8, -10), (-14.2, -4 + sin(walk))])
            pen.blob(
                coat,
                [
                    (-13.4, -12), (-11.6, -17), (-4, -17), (3, -18), (7.4, -21.8), (12, -18.6), (14, -11.4), (8, -6),
                    (-9, -6.2),
                ])
            pen.blob(shade, [(-12.4, -9.4), (0, -9.4), (12, -9.6), (8, -6), (-9, -6.2)])
            pen.leg(coat, hoof: hoof, hip: (-9.4, -8), reach: 2.6, phase: walk)
            pen.leg(coat, hoof: hoof, hip: (9.6, -8), reach: 2.6, phase: walk + 1.7)
            pen.shape(shade, [(10, -13), (17, -10), (12.4, -3.6)])
            pen.shape(
                coat, [(9, -18.4), (15, -19.6), (19.6, -18.2), (23.8, -10.6), (22.8, -7.2), (18.4, -7.4), (11, -10.4)])
            pen.shape(pen.ink.ridge, [(21.6, -11.6), (23.8, -10.6), (22.8, -7.2), (19.6, -7.3), (19.4, -9.4)])
            var horns = Path.caribbeanCurve([(15.4, -18.8), (12.2, -21), (11.6, -24.6), (14.2, -27.4)])
            horns.addPath(.caribbeanCurve([(18.2, -18.4), (21.6, -20), (23.2, -23.4), (21.6, -26.8)]))
            pen.context.stroke(
                horns, with: .color(pen.ink.pale), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
            pen.shape(shade, [(14.4, -17.4), (8.6, -17.6), (12.6, -14.2)])
        }
    }
#endif
