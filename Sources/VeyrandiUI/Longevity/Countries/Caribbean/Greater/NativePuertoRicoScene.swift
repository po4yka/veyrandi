#if os(iOS)
    import SwiftUI

    enum NativePuertoRicoScene {
        static let walls = NativeCaribbeanPen.layer { pen, ink in
            let sand = ink.caribbeanSand.mix(with: ink.slope, by: 0.5)
            let upper = Path.polygon([(118, 120), (122, 78), (176, 68), (220, 68), (220, 120)])
            pen.fill(ink.slope, upper)
            pen.within(upper).stones(ink.stone, CGRect(x: 118, y: 76, width: 60, height: 24), course: 4, block: 6)
            for step in 0..<5 {
                let left = 123 + Double(step) * 10.4, top = 72.6 - Double(step) * 1.94
                pen.shape(ink.slope, [(left, top + 7), (left, top), (left + 6.8, top - 1.3), (left + 6.8, top + 6)])
                pen.shape(
                    ink.stone, [(left, top), (left + 6.8, top - 1.3), (left + 6.8, top + 0.4), (left, top + 1.7)])
            }
            for left in [203.0, 212.4] {
                pen.box(ink.slope, left, 62.6, 6.4, 6)
                pen.box(ink.stone, left, 62.6, 6.4, 1.6)
            }
            let lower = Path.polygon([(84, 126), (91, 98), (95, 94), (170, 82), (178, 126)])
            pen.fill(sand, lower)
            let face = pen.within(lower)
            face.stones(ink.caribbeanSand, CGRect(x: 84, y: 100, width: 92, height: 24), course: 4, block: 7)
            face.shape(ink.slope, [(84, 126), (91, 98), (95, 97), (90, 126)])
            pen.shape(ink.stone, [(90, 97.4), (91.4, 92.6), (171, 80), (171, 84.4)])
            for step in 0..<6 {
                let left = 95 + Double(step) * 11.4, top = 89.4 - Double(step) * 1.8
                pen.shape(sand, [(left, top + 4.6), (left, top), (left + 7.4, top - 1.2), (left + 7.4, top + 3.6)])
                pen.shape(ink.pale, [(left, top), (left + 7.4, top - 1.2), (left + 7.4, top + 0.2), (left, top + 1.4)])
            }
        }

        static let bastion = NativeCaribbeanPen.layer { pen, ink in
            let front = Path.polygon([(142, 130), (156, 93), (187, 88), (191, 130)])
            let side = Path.polygon([(191, 130), (187, 88), (220, 97), (220, 130)])
            pen.fill(ink.caribbeanSand, front)
            let lit = pen.within(front)
            lit.stones(
                ink.accent.mix(with: ink.stone, by: 0.6), CGRect(x: 142, y: 98, width: 50, height: 30), course: 4,
                block: 7)
            lit.stones(ink.pale, CGRect(x: 146, y: 102, width: 46, height: 26), course: 8, block: 9)
            pen.fill(ink.caribbeanSand.mix(with: ink.mid, by: 0.55), side)
            pen.within(side).stones(
                ink.caribbeanSand.mix(with: ink.ridge, by: 0.6), CGRect(x: 190, y: 98, width: 30, height: 30),
                course: 4, block: 7)
            pen.shape(ink.pale, [(154, 96), (155.6, 91.6), (188, 86.4), (188.4, 90.6)])
            pen.shape(ink.slope, [(188, 86.4), (220, 95), (220, 99.4), (188.4, 90.6)])
            garita(pen, ink)
        }

        private static func garita(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            let warm = ink.caribbeanSand.mix(with: ink.pale, by: 0.45),
                dusk = ink.caribbeanSand.mix(with: ink.mid, by: 0.5)
            for (level, half) in [(97.0, 6.0), (92.4, 9.4), (87.8, 12.8)] {
                pen.bar(warm, 187 - half, level - 3, half * 2, 5)
                pen.within(
                    Capsule().path(in: CGRect(x: 187 - half, y: level - 3, width: half * 2, height: 5))
                )
                .box(dusk, 187 + half * 0.2, level - 3, half, 5)
            }
            pen.bar(ink.pale, 171.4, 81.6, 31.2, 4.4)
            pen.bar(ink.stone, 190, 81.6, 12.6, 4.4)
            pen.box(warm, 174, 50, 26, 32)
            pen.box(ink.pale, 174, 50, 5, 32)
            pen.box(dusk, 190.4, 50, 9.6, 32)
            pen.stones(
                ink.accent.mix(with: ink.stone, by: 0.6), CGRect(x: 175, y: 55, width: 15, height: 24), course: 4,
                block: 5)
            for (left, width) in [(181.6, 4.0), (193.4, 3.0)] {
                pen.bar(ink.pale, left - 1.2, 56.8, width + 2.4, 17)
                pen.bar(ink.deep, left, 58, width, 14.6)
            }
            pen.bar(ink.pale, 171, 46.4, 32, 4.6)
            pen.bar(ink.stone, 190.4, 46.4, 12.6, 4.6)
            pen.box(ink.slope, 174, 50.6, 26, 1.1)
            let cap = Path { path in
                path.move(to: CGPoint(x: 173, y: 47))
                path.addQuadCurve(to: CGPoint(x: 187, y: 25), control: CGPoint(x: 173, y: 29))
                path.addQuadCurve(to: CGPoint(x: 201, y: 47), control: CGPoint(x: 201, y: 29))
                path.closeSubpath()
            }
            pen.fill(warm, cap)
            pen.within(cap).shape(dusk, [(188, 22), (192, 34), (192, 48), (204, 48), (204, 22)])
            pen.within(cap).shape(ink.pale, [(172, 48), (174, 34), (182, 26), (178, 36), (177, 48)])
            pen.box(warm, 184.4, 23.4, 5.2, 3)
            pen.oval(ink.pale, 187, 20.6, 7, 7)
            pen.within(Path(ellipseIn: CGRect(x: 183.5, y: 17.1, width: 7, height: 7))).box(ink.stone, 188, 16, 4, 9)
        }

        static let shore = NativeCaribbeanPen.layer { pen, ink in
            pen.sea(ink.caribbeanLagoon, top: 117, from: 26)
            pen.swell(ink.slope, [(46, 120.4, 26), (64, 125, 30)])
            pen.ripples([(50, 123.6, 12), (72, 120.4, 10)])
            for reef in [
                [(78.0, 122.0), (81, 115), (87, 111), (93, 113), (98, 111), (103, 117), (106, 122)],
                [(104, 123), (107, 117), (113, 114.6), (118, 118), (122, 123)],
            ] { pen.rock(.polygon(reef), lit: ink.slope, body: ink.mid, dark: ink.ridge) }
            pen.surf(72, 128, 121, height: 2.6)
            let lawn = Path.caribbeanLand([(74, 132), (92, 126), (118, 122.6), (150, 121), (186, 118), (220, 114)])
            pen.fill(ink.leaf, lawn)
            pen.within(lawn).shape(ink.caribbeanLeaf, [(110, 132), (140, 126), (180, 124), (220, 119), (220, 132)])
            for (across, level) in [(104.0, 128.0), (146.0, 125.0), (176.0, 126.4)] {
                for lean in [-2.0, 0.0, 2.0] {
                    pen.shape(
                        ink.caribbeanShade,
                        [(across - 0.8 + lean * 0.3, level), (across + lean, level - 4), (across + 0.8, level)])
                }
            }
            pen.grove([(200, 125, 16), (214, 123, 20)])
            pen.blossoms(ink.roof, [(196, 119), (203, 121), (209, 115), (217, 117)])
            pen.box(ink.ridge, 131, 120.6, 1.8, 6)
            pen.context.ground(ink)
        }

        static func kite(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink)
            let across = 56 + 62 * travel, level = 66 - 30 * travel + 2 * sin(travel * 5 * .pi)
            let slack = 26 * (1 - travel)
            pen.line(
                ink.mid, 0.8, [(across, level), (across + 5 + slack * 0.1, level + 34 + slack * 0.4), (131.8, 121)])
            for (step, tint) in [(0.0, ink.accent), (1.0, ink.leaf), (2.0, ink.accent), (3.0, ink.leaf)] {
                let (left, top) = tail(step + 1, across, level, travel),
                    (next, low) = tail(step + 2, across, level, travel)
                pen.wire(
                    ink.roof, 1.2,
                    [step == 0 ? tail(0.6, across, level, travel) : (left, top), (left, top), (next, low)])
                let bow = pen.moved(left, top, turn: 34 * sin(step * 1.4 + travel * 6 * .pi))
                bow.shape(tint, [(0, 0), (-4.4, -2.6), (-4.4, 2.6)])
                bow.shape(tint, [(0, 0), (4.4, -2.6), (4.4, 2.6)])
                bow.oval(ink.pale, 0, 0, 1.8, 1.8)
            }
            let sail = pen.moved(across, level, turn: 24 + 8 * sin(travel * 4 * .pi))
            sail.shape(ink.accent, [(0, -17), (-12, -3), (0, -3)])
            sail.shape(ink.caribbeanSand, [(0, -17), (12, -3), (0, -3)])
            sail.shape(ink.leaf, [(-12, -3), (0, -3), (0, 16)])
            sail.shape(ink.roof, [(12, -3), (0, -3), (0, 16)])
            sail.wire(ink.deep, 0.9, [(0, -17), (0, 16)])
            sail.wire(ink.deep, 0.9, [(-12, -3), (12, -3)])
            sail.oval(ink.pale, 0, -3, 4.6, 4.6)
            sail.oval(ink.deep, 0, -3, 1.8, 1.8)
        }

        private static func tail(_ step: Double, _ across: Double, _ level: Double, _ travel: Double) -> (
            Double, Double
        ) {
            let wave = sin(step * 1.5 - travel * 7 * .pi)
            return (across - 4.6 - step * 3.6 + wave * step * 0.8, level + 11 + step * 5.4 + wave)
        }
    }
#endif
