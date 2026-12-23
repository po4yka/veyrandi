#if os(iOS)
    import SwiftUI

    enum NativeHaitiScene {
        static let citadel = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.haze, [(122, 100), (150, 84), (180, 74), (220, 66)])
            let lit = ink.roof.mix(with: ink.stone, by: 0.76), warm = ink.roof.mix(with: ink.slope, by: 0.78)
            pen.shape(ink.roof, [(170, 50), (176, 40), (216, 45), (224, 56)])
            pen.shape(ink.caribbeanCoral, [(176, 40), (216, 45), (217, 46.6), (175, 41.6)])
            let right = Path { path in
                path.move(to: CGPoint(x: 160, y: 92))
                path.addLine(to: CGPoint(x: 162, y: 46))
                path.addLine(to: CGPoint(x: 220, y: 54))
                path.addLine(to: CGPoint(x: 220, y: 92))
            }
            let left = Path { path in
                path.move(to: CGPoint(x: 98, y: 94))
                path.addQuadCurve(to: CGPoint(x: 107, y: 58), control: CGPoint(x: 106, y: 80))
                path.addLine(to: CGPoint(x: 134, y: 50))
                path.addLine(to: CGPoint(x: 136, y: 94))
            }
            pen.fill(warm, right)
            masonry(pen.within(right), ink.mid, CGRect(x: 160, y: 52, width: 60, height: 40))
            pen.fill(lit, left)
            masonry(pen.within(left), ink.slope, CGRect(x: 98, y: 58, width: 38, height: 36))
            pen.shape(ink.ridge, [(106.6, 59.6), (107, 57), (134, 49), (134, 51.4)])
            pen.shape(ink.ridge, [(161, 48), (161, 45), (220, 53), (220, 56)])
            for (across, level) in [(115.0, 64.0), (125.0, 61.4), (176.0, 60.0), (191.0, 62.0), (206.0, 64.0)] {
                pen.arch(ink.deep, across, level, 4, 6.4)
            }
            prow(pen, ink)
        }

        static let forest = NativeCaribbeanPen.layer { pen, ink in
            let peak = Path.caribbeanLand([
                (56, 131), (72, 120), (86, 106), (98, 90), (108, 82), (126, 79), (150, 78), (176, 80), (220, 78),
            ])
            pen.fill(ink.leaf, peak)
            pen.within(peak).shape(
                ink.caribbeanShade, [(150, 74), (138, 92), (150, 106), (142, 132), (220, 132), (220, 74)])
            pen.grove([
                (92, 104, 22), (110, 90, 22), (130, 87, 22), (152, 86, 22), (176, 88, 24), (200, 86, 24), (217, 90, 20),
                (80, 120, 24), (104, 110, 26), (126, 104, 26), (150, 104, 26), (176, 106, 28), (204, 106, 28),
            ])
            pen.canopy(
                CGRect(x: 176, y: 88, width: 40, height: 19), dark: ink.roof.mix(with: ink.deep, by: 0.3),
                body: ink.roof,
                light: ink.caribbeanCoral)
        }

        static let road = NativeCaribbeanPen.layer { pen, ink in
            pen.grove([(86, 128, 26), (110, 124, 28), (134, 122, 28)])
            pen.shape(ink.ridge, [(193, 126), (195, 104), (190, 98), (196, 101), (201, 97), (198, 104), (200, 126)])
            pen.royalPalm(158, base: 126, height: 56)
            pen.royalPalm(174, base: 126, height: 42)
            banana(pen.moved(126, 127), ink)
            banana(pen.moved(212, 127, scale: 1.1), ink)
            pen.land(ink.caribbeanSand, [(48, 132), (70, 126.6), (110, 124.4), (220, 123.4)])
            pen.land(ink.accent.mix(with: ink.stone, by: 0.55), [(62, 132), (100, 128.4), (220, 127.4)])
            pen.agave(74, base: 128, reach: 7)
            pen.context.ground(ink)
        }

        private static func masonry(_ pen: NativeCaribbeanPen, _ color: Color, _ frame: CGRect) {
            for level in stride(from: frame.minY + 8, to: frame.maxY, by: 9) {
                pen.box(color, frame.minX, level, frame.width, 0.8)
            }
            pen.stones(color, frame, course: 3, block: 4.6)
        }

        private static func prow(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            let bow = Path { path in
                path.move(to: CGPoint(x: 114, y: 96))
                path.addQuadCurve(to: CGPoint(x: 128, y: 30), control: CGPoint(x: 126, y: 72))
                path.addQuadCurve(to: CGPoint(x: 164, y: 30), control: CGPoint(x: 146, y: 20))
                path.addQuadCurve(to: CGPoint(x: 176, y: 96), control: CGPoint(x: 166, y: 72))
                path.closeSubpath()
            }
            pen.fill(ink.roof.mix(with: ink.pale, by: 0.78), bow)
            let wall = pen.within(bow)
            wall.shape(ink.roof.mix(with: ink.stone, by: 0.74), [(139, 16), (136, 100), (180, 100), (170, 16)])
            wall.shape(ink.roof.mix(with: ink.mid, by: 0.76), [(154, 16), (158, 100), (184, 100), (170, 16)])
            masonry(wall, ink.slope, CGRect(x: 114, y: 32, width: 42, height: 60))
            masonry(wall, ink.ridge, CGRect(x: 157, y: 32, width: 22, height: 60))
            for (left, top) in [
                (132.6, 37.0), (145.0, 35.0), (157.0, 37.4), (131.6, 53.0), (145.0, 52.0), (158.0, 53.6),
            ] {
                pen.arch(ink.deep, left, top, 4.4, 7)
            }
            var cornice = Path()
            cornice.move(to: CGPoint(x: 126.8, y: 32))
            cornice.addQuadCurve(to: CGPoint(x: 165.2, y: 32), control: CGPoint(x: 146, y: 21))
            cornice.addLine(to: CGPoint(x: 165.2, y: 29.4))
            cornice.addQuadCurve(to: CGPoint(x: 126.8, y: 29.4), control: CGPoint(x: 146, y: 18.6))
            cornice.closeSubpath()
            pen.fill(ink.roof.mix(with: ink.ridge, by: 0.72), cornice)
            wall.shape(
                ink.caribbeanLeaf, [(112, 98), (120, 76), (124, 84), (130, 72), (134, 86), (142, 78), (148, 98)])
        }

        private static func banana(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.shape(ink.caribbeanLeaf, [(-2, 0), (-1.2, -17), (1.2, -17), (2, 0)])
            for (tip, level, lift, color) in [
                (-14.0, -14.0, 10.0, ink.caribbeanShade), (14.0, -13.0, 10.0, ink.caribbeanShade),
                (-12.0, -25.0, 6.0, ink.leaf), (12.0, -26.0, 6.0, ink.leaf), (1.0, -34.0, 0.0, ink.caribbeanLeaf),
            ] {
                var leaf = Path()
                leaf.move(to: CGPoint(x: 0, y: -15))
                leaf.addQuadCurve(to: CGPoint(x: tip, y: level), control: CGPoint(x: tip * 0.4 - 3, y: level - lift))
                leaf.addQuadCurve(
                    to: CGPoint(x: 0, y: -15), control: CGPoint(x: tip * 0.6 + 3, y: level + 5 - lift * 0.2))
                pen.fill(color, leaf)
                pen.wire(ink.caribbeanMint, 0.8, [(0, -15), (tip * 0.8, level * 0.86 - 3)])
            }
        }

        static func tapTap(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let road = NativeCaribbeanPen(context: context, ink: ink).moved(48 + 92 * travel, 129.4)
            let pen = road.moved(0, -0.5 + 0.5 * sin(travel * 26 * .pi), turn: 0.6 * sin(travel * 13 * .pi))
            pen.wire(ink.deep, 1, [(-24, -28), (-24, -24), (13, -24), (13, -28)])
            pen.bar(ink.caribbeanSand, -22, -30.6, 10, 6)
            pen.box(ink.roof, -22, -28.4, 10, 1.3)
            pen.box(ink.leaf, -10.6, -31.4, 9, 7)
            pen.bar(ink.caribbeanRose, -0.8, -29, 12.4, 4.6)
            pen.box(ink.accent, -26, -23, 39, 18)
            for bay in 0..<4 {
                let left = -24.4 + Double(bay) * 9
                pen.arch(ink.pale, left, -20.6, 7.8, 8.6)
                pen.arch(ink.deep, left + 1, -19.6, 5.8, 7.6)
                pen.shape(
                    bay.isMultiple(of: 2) ? ink.roof : ink.leaf,
                    [(left, -8), (left + 3.9, -10.8), (left + 7.8, -8), (left + 3.9, -5.4)])
                pen.oval(ink.pale, left + 3.9, -8.1, 2, 2)
            }
            for scallop in 0..<9 {
                let color = scallop.isMultiple(of: 2) ? ink.roof : ink.pale
                pen.oval(color, -23.8 + Double(scallop) * 4.3, -22.4, 4.4, 3.6)
            }
            pen.box(ink.caribbeanMint, -27, -24.4, 41, 2)
            pen.shape(ink.roof, [(13, -20), (21.6, -20), (25.4, -13), (33.6, -11.4), (34.6, -5), (13, -5)])
            pen.shape(ink.pale, [(13, -9), (34, -8.6), (34.3, -7), (13, -7.4)])
            pen.shape(ink.deep, [(15, -18), (20.6, -18), (23.6, -12.6), (15, -12.6)])
            pen.shape(ink.caribbeanMint, [(12.6, -20), (24.6, -20.6), (26, -18.4), (12.6, -18.4)])
            pen.oval(ink.pale, 32.8, -9.6, 2.8, 3.2)
            pen.box(ink.pale, -28, -5.4, 64, 1.9)
            for axle in [-15.6, 24.0] {
                road.oval(ink.deep, axle, -4.8, 9.6, 9.6)
                road.oval(ink.accent, axle, -4.8, 5.8, 5.8)
                let angle = travel * 20
                for spoke in [0.0, .pi / 2] {
                    road.wire(
                        ink.pale, 0.9,
                        [
                            (axle - cos(angle + spoke) * 2.2, -4.8 - sin(angle + spoke) * 2.2),
                            (axle + cos(angle + spoke) * 2.2, -4.8 + sin(angle + spoke) * 2.2),
                        ])
                }
            }
        }
    }
#endif
