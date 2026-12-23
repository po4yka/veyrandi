#if os(iOS)
    import SwiftUI

    enum NativeHondurasScene {
        static let hills: NativeCountryDrawing = { context, ink in
            let shade = ink.leaf.mix(with: ink.deep, by: 0.45)
            context.americasLand(
                ink.slope, [(30, 132), (60, 100), (84, 76), (110, 66), (140, 48), (176, 38), (200, 46), (220, 42)])
            context.americasCanopy(
                shade,
                [
                    (62, 108, 18), (78, 96, 24), (98, 84, 28), (118, 72, 30), (212, 48, 34), (220, 70, 30),
                ], floor: 116)
            context.americasCanopy(ink.leaf, [(68, 112, 16), (88, 102, 22), (108, 94, 24), (216, 76, 28)], floor: 118)
        }

        static let acropolis: NativeCountryDrawing = { context, ink in
            for tier in 0..<6 {
                let top = 54 + Double(tier) * 11, half = 26 + Double(tier) * 6.4
                context.americasShape(
                    ink.pale, [(168 - half, top), (168 + half, top), (170 + half, top + 11), (166 - half, top + 11)])
                context.americasShape(
                    ink.stone,
                    [
                        (168 + half * 0.55, top), (168 + half, top), (170 + half, top + 11),
                        (170 + half * 0.55, top + 11),
                    ])
                context.americasBox(ink.mid, 165 - half, top + 9.6, half * 2 + 6, 1.4)
            }
            context.americasShape(ink.stone, [(154, 54), (182, 54), (188, 120), (148, 120)])
            for row in 0..<15 {
                let top = 55 + Double(row) * 4.4, half = 11 + Double(row) * 0.36
                for column in 0..<4 {
                    let width = half * 2 / 4
                    let left = 168 - half + Double(column) * width
                    let color = (row + column).isMultiple(of: 3) ? ink.ridge : ink.mid
                    context.americasBox(color, left + 0.8, top, width - 1.6, 2.6)
                }
            }
            context.americasBox(ink.pale, 146, 34, 44, 20)
            context.americasBox(ink.stone, 176, 34, 14, 20)
            context.americasBox(ink.pale, 143, 31, 50, 4)
            context.americasBox(ink.stone, 152, 27, 14, 4)
            context.americasBox(ink.stone, 172, 25, 9, 6)
            for left in [150.0, 164, 179] { context.americasBox(ink.deep, left, 40, 7, 14) }
        }

        static let court: NativeCountryDrawing = { context, ink in
            context.americasLand(ink.leaf, [(28, 132), (56, 122), (90, 117), (220, 117)])
            context.americasShape(ink.stone, [(74, 126), (80, 112), (104, 112), (124, 126)])
            context.americasShape(ink.pale, [(80, 112), (80, 98), (100, 98), (104, 112)])
            context.americasBox(ink.stone, 94, 98, 7, 14)
            context.americasBox(ink.pale, 78, 95, 25, 3.4)
            for left in [83.0, 91] { context.americasBox(ink.deep, left, 102, 4, 10) }
            for step in 0..<3 {
                context.americasBox(
                    ink.ridge, 79 - Double(step) * 1.6, 115 + Double(step) * 3.6, 30 + Double(step) * 5, 1)
            }
            context.americasShape(
                ink.roof.mix(with: ink.pale, by: 0.35),
                [(198, 128), (197, 88), (200, 82), (206, 80), (212, 82), (215, 88), (214, 128)])
            context.americasShape(
                ink.roof, [(209, 81), (212, 82), (215, 88), (214, 128), (209, 128)])
            for (index, top) in [87.0, 95, 103, 111, 119].enumerated() {
                let inset = index.isMultiple(of: 2) ? 2.0 : 3.6
                context.americasBox(ink.deep, 197 + inset, top, 18 - inset * 2, 1.4)
                context.americasOval(ink.pale, 204, top + 2.4, 4, 3.6)
            }
            context.americasBox(ink.stone, 194, 125, 24, 4)
            context.ground(ink)
        }

        static func macaws(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, seat) in [CGPoint.zero, CGPoint(x: -21, y: 17)].enumerated() {
                let bird = context.americasPlaced(
                    CGPoint(x: 66 + 48 * travel + seat.x, y: 64 - 32 * travel + seat.y), scale: 0.95, turn: -14)
                let lift = 11 + 6 * sin(travel * 22 + Double(index) * 1.3)
                bird.americasShape(ink.mid, [(0, -1), (-6, -lift), (-1, -lift - 3), (4, -1)])
                bird.americasShape(ink.accent, [(-7, -1), (-28, 4), (-8, 2)])
                bird.americasShape(ink.roof, [(-6, -2), (-24, 1), (-7, 1.6)])
                bird.americasBlob(ink.roof, [(-9, 0), (-2, -4), (8, -5), (13, -3), (10, 2), (0, 4)])
                bird.americasOval(ink.pale, 8.6, -4, 3.4, 3)
                bird.americasBlob(ink.deep, [(11.4, -4), (15, -2.6), (14, 2), (11.6, 0)])
                bird.americasShape(ink.mid, [(-5, 0), (-15, -lift - 1), (-9, -lift - 4), (5, -1)])
                bird.americasShape(ink.accent, [(-3, 0), (-9, -lift * 0.72), (-4, -lift * 0.78), (5, -1)])
                bird.americasShape(ink.roof, [(-1, 0.6), (-4, -lift * 0.42), (1, -lift * 0.46), (6, -0.6)])
            }
        }
    }

    enum NativeMexicoScene {
        static let hill: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 194, y: 28), radius: 14, ink)
            context.americasLand(
                ink.mid,
                [(70, 116), (104, 92), (130, 70), (168, 56), (192, 50), (206, 58), (220, 62)], floor: 116)
        }

        static let pyramid: NativeCountryDrawing = { context, ink in
            for tier in 0..<5 {
                let step = Double(tier), top = 36 + step * 15.4, base = top + 15.4
                let left = 130 - step * 16.4, right = 164 + step * 13, corner = 150 + step * 4.6
                context.americasShape(
                    ink.pale, [(left, top), (corner, top), (corner + 3.4, base), (left - 12, base)])
                context.americasShape(
                    ink.stone, [(corner, top), (right, top), (right + 9, base), (corner + 3.4, base)])
                context.americasBox(ink.mid, left - 12, base - 1.6, right - left + 21, 1.6)
                let center = (left + corner) / 2, foot = (left - 12 + corner + 3.4) / 2, half = 4.6 + step * 1.1
                context.americasShape(
                    ink.stone,
                    [(center - half, top), (center + half, top), (foot + half + 1, base), (foot - half - 1, base)])
                for riser in 0..<4 {
                    let part = (Double(riser) + 0.6) / 4, middle = center + (foot - center) * part
                    context.americasBox(ink.ridge, middle - half, top + 15.4 * part, half * 2, 0.9)
                }
            }
            context.americasBox(ink.pale, 134, 32, 20, 4)
            context.americasBox(ink.stone, 148, 32, 10, 4)
        }

        static let garden: NativeCountryDrawing = { context, ink in
            context.americasLand(ink.ridge, [(16, 132), (30, 118), (52, 111), (130, 112), (220, 112)])
            for (left, top, width) in [(156.0, 108.0, 70.0), (150.0, 119.0, 76.0)] {
                context.americasShape(
                    ink.stone, [(left + 6, top), (220, top), (220, top + 11), (left, top + 11)])
                context.americasBox(ink.pale, left + 3, top, 220 - left, 4.4)
                for step in 0..<5 { context.americasBox(ink.roof, left + 8 + Double(step) * 13, top + 1.4, 7, 1.6) }
            }
            for (center, base, size) in [(66.0, 129.0, 13.0), (138.0, 130.0, 19.0), (98.0, 127.0, 10.0)] {
                agave(&context, ink, CGPoint(x: center, y: base), size)
            }
            let fruit = ink.roof
            for (left, top, width) in [
                (192.0, 108.0, 16.0), (184.0, 96.0, 13.0), (201.0, 93.0, 14.0), (208.0, 104.0, 13.0),
                (193.0, 84.0, 11.0), (206.0, 80.0, 11.0),
            ] {
                context.americasOval(fruit, left + width * 0.18, top - 2.4, 3, 4)
                context.americasOval(fruit, left + width * 0.56, top - 2.6, 3, 4)
                context.americasOval(
                    top > 100 || width < 12 ? ink.leaf : ink.leaf.mix(with: ink.deep, by: 0.25), left, top, width,
                    width * 1.35)
            }
            context.ground(ink)
        }

        private static func agave(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, _ size: Double
        ) {
            let light = ink.leaf.mix(with: ink.pale, by: 0.4)
            for (index, angle) in [-78.0, 78, -52, 52, -28, 28, 0].enumerated() {
                let leaf = context.americasPlaced(foot, scale: size / 20, turn: angle)
                leaf.americasShape(
                    index.isMultiple(of: 2) ? ink.leaf : light, [(-2.6, 0), (-3.4, -9), (0, -24), (3.4, -9), (2.6, 0)])
            }
        }

        static func balloon(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeCountryTraffic.balloon(&context, ink, CGPoint(x: 60 + 32 * travel, y: 74 - 48 * travel))
        }
    }

    enum NativePeruScene {
        static let peaks: NativeCountryDrawing = { context, ink in
            context.americasLand(
                ink.slope,
                [(40, 132), (62, 104), (80, 90), (100, 86), (150, 70), (184, 46), (202, 40), (220, 52)])
            context.americasShape(
                ink.mid,
                [
                    (70, 132), (84, 104), (90, 88), (97, 76), (103, 74), (109, 84), (114, 78), (121, 58), (129, 34),
                    (137, 17), (144, 11), (152, 13), (160, 27), (167, 47), (178, 66), (196, 88), (220, 104), (220, 132),
                ])
            context.americasShape(
                ink.ridge,
                [
                    (144, 11), (152, 13), (160, 27), (167, 47), (178, 66), (196, 88), (220, 104), (220, 132),
                    (140, 132),
                    (148, 100), (141, 76), (150, 52), (143, 32),
                ])
            context.americasShape(ink.ridge, [(103, 74), (109, 84), (112, 104), (100, 112), (104, 92)])
            for moss: NativeAmericasPoints in [
                [(129, 34), (137, 17), (139, 26), (136, 38), (139, 46), (131, 60), (127, 74), (121, 82), (121, 58)],
                [(160, 27), (167, 47), (178, 66), (172, 66), (165, 58), (163, 46), (158, 38)],
                [
                    (84, 104), (90, 88), (95, 96), (101, 90), (108, 100), (114, 88), (121, 96), (128, 86), (134, 98),
                    (146, 88), (154, 98), (164, 84), (172, 92), (182, 78), (196, 88), (220, 104), (220, 124), (76, 124),
                ],
            ] { context.americasShape(ink.leaf.mix(with: ink.deep, by: 0.3), moss) }
            for (left, top, width) in [(112.0, 52.0, 46.0)] {
                context.americasPill(ink.pale, left, top, width, 6)
                context.americasPill(ink.pale, left + width * 0.25, top - 4, width * 0.45, 7)
            }
        }

        static let citadel: NativeCountryDrawing = { context, ink in
            context.americasLand(ink.leaf, [(84, 132), (108, 108), (136, 98), (180, 90), (220, 82)])
            for (left, top) in [
                (112.0, 94.0), (134.0, 87.0), (156.0, 81.0), (178.0, 77.0), (200.0, 72.0),
            ] {
                context.americasShape(
                    ink.stone,
                    [(left + 12, top + 6), (left + 19, top + 6), (left + 19, top + 18), (left + 12, top + 18)])
                context.americasShape(
                    ink.pale,
                    [
                        (left, top + 18), (left, top + 6), (left + 6.5, top - 3), (left + 13, top + 6),
                        (left + 13, top + 18),
                    ])
                for start in [left + 2.4, left + 7.6] {
                    context.americasShape(
                        ink.deep,
                        [(start, top + 12), (start + 0.6, top + 8), (start + 2.4, top + 8), (start + 3, top + 12)])
                }
            }
        }

        static let terraces: NativeCountryDrawing = { context, ink in
            for level in 0..<4 {
                let top = 107 + Double(level) * 6, left = 92 - Double(level) * 15
                context.americasShape(
                    level.isMultiple(of: 2) ? ink.stone : ink.slope,
                    [(left - 8, top + 7), (left + 2, top), (220, top - 1), (220, top + 7)])
                context.americasShape(
                    ink.leaf, [(left, top + 1.8), (left + 3, top - 0.6), (220, top - 1.6), (220, top + 1)])
                for step in 0..<8 {
                    context.americasBox(
                        ink.mid, left + 10 + Double(step) * 17 + Double(level) * 5, top + 3.4, 5, 0.9)
                }
            }
            for step in 0..<6 {
                context.americasBox(ink.pale, 186 - Double(step) * 2.6, 105 + Double(step) * 4, 12, 2.4)
            }
            context.ground(ink)
        }

        static func llama(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let llama = context.americasPlaced(CGPoint(x: 52 + 54 * travel, y: 129))
            let wool = ink.accent.mix(with: ink.pale, by: 0.62), shade = ink.accent.mix(with: ink.mid, by: 0.5)
            for (index, foot) in [(-10.0), -6, 7, 11].enumerated() {
                let step = 3 * sin(travel * 30 + Double(index) * 1.6) * (1 - travel)
                llama.americasShape(
                    index.isMultiple(of: 2) ? shade : wool,
                    [(foot - 1.8, -14), (foot + 2, -14), (foot + 1.4 + step, 0), (foot - 1.2 + step, 0)])
            }
            llama.americasBlob(
                wool, [(-15, -12), (-16, -23), (-8, -27), (4, -25), (11, -27), (15, -18), (11, -11), (0, -10)])
            llama.americasBlob(wool, [(6, -18), (10, -30), (11, -44), (17, -44), (17, -30), (15, -17)])
            llama.americasBlob(wool, [(10, -40), (11, -47), (18, -46), (25, -42), (23, -38), (16, -38)])
            for left in [11.0, 14.6] { llama.americasShape(wool, [(left, -44), (left + 1, -51), (left + 3.2, -44)]) }
            llama.americasShape(ink.roof, [(-9, -25.4), (4, -25), (5, -14), (-10, -14)])
            for (top, color) in [(-22.0, ink.accent), (-18.6, ink.pale)] {
                llama.americasBox(color, -9.6, top, 14.4, 1.6)
            }
            llama.americasShape(ink.roof, [(10.4, -34), (17, -34), (16.8, -31), (10, -31)])
            llama.disc(CGPoint(x: 18, y: -42.4), 0.9, ink.ground.mix(with: ink.deep, by: 0.6))
        }
    }
#endif
