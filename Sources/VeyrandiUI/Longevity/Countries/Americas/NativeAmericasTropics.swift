#if os(iOS)
    import SwiftUI

    enum NativeColombiaScene {
        static let ridges: NativeCountryDrawing = { context, ink in
            context.americasLand(
                ink.slope,
                [(40, 132), (66, 96), (88, 74), (110, 70), (132, 48), (156, 42), (184, 58), (204, 46), (220, 44)])
            for (left, top, width) in [(94.0, 74.0, 60.0), (150.0, 64.0, 66.0)] {
                context.americasPill(ink.pale, left, top, width, 6)
                context.americasPill(ink.pale, left + width * 0.2, top - 4, width * 0.5, 7)
            }
            context.americasLand(ink.mid, [(18, 132), (50, 104), (84, 90), (124, 92), (160, 74), (194, 78), (220, 68)])
        }

        static let palms: NativeCountryDrawing = { context, ink in
            for (center, base, top) in [
                (92.0, 112.0, 50.0), (110.0, 116.0, 30.0), (126.0, 112.0, 58.0), (146.0, 112.0, 14.0),
                (166.0, 108.0, 40.0), (184.0, 104.0, 22.0), (206.0, 104.0, 34.0),
            ] { waxPalm(&context, ink, CGPoint(x: center, y: base), top) }
            context.americasLand(ink.ridge, [(52, 132), (90, 114), (130, 104), (176, 104), (220, 92)])
        }

        private static func waxPalm(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, _ top: Double
        ) {
            context.americasBox(ink.stone, foot.x - 1.1, top, 2.2, foot.y - top)
            context.americasBox(ink.ridge, foot.x + 0.3, top, 0.8, foot.y - top)
            for (side, drop, lift) in [
                (-9.0, 3.0, -7.0), (9.0, 3.0, -7.0), (-7.0, 8.0, -1.0), (7.0, 8.0, -1.0), (-5.0, -6.0, -6.0),
                (5.0, -6.0, -6.0), (0.0, -8.0, -4.0),
            ] {
                var frond = Path()
                frond.move(to: CGPoint(x: foot.x - 1, y: top + 1))
                frond.addQuadCurve(
                    to: CGPoint(x: foot.x + side, y: top + drop),
                    control: CGPoint(x: foot.x + side * 0.7, y: top + lift))
                frond.addQuadCurve(
                    to: CGPoint(x: foot.x + 1, y: top + 1),
                    control: CGPoint(x: foot.x + side * 0.4, y: top + lift * 0.2 + 2))
                context.fill(frond, with: .color(ink.leaf))
            }
        }

        static let farm: NativeCountryDrawing = { context, ink in
            let front = CGRect(x: 152, y: 98, width: 52, height: 26)
            context.wall(front, ink)
            context.hip(front, height: 11, ink.roof)
            context.americasBox(ink.roof, 150, 111, 56, 1.4)
            for post in 0..<8 { context.americasBox(ink.roof, 152 + Double(post) * 7.2, 98, 1.3, 26) }
            context.americasBox(ink.accent, 152, 107, 52, 1.2)
            context.windows(CGRect(x: 154, y: 99, width: 48, height: 9), columns: 6, rows: 1, ink.deep)
            context.windows(CGRect(x: 154, y: 112, width: 48, height: 13), columns: 6, rows: 1, ink.deep)
            for (center, top, width) in [
                (138.0, 111.0, 13.0), (147.0, 113.0, 11.0), (209.0, 107.0, 14.0), (218.0, 104.0, 16.0),
            ] { context.americasOval(ink.leaf, center - width / 2, top, width, 14) }
            context.americasLand(ink.deep, [(30, 132), (60, 126), (110, 122.6), (220, 122.6)])
            context.ground(ink)
        }

        static func jeep(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let jeep = context.americasPlaced(CGPoint(x: 54 + 50 * travel, y: 127))
            for (left, top, color) in [(0.0, -23.0, ink.stone), (9.0, -23.6, ink.pale), (4.0, -28.0, ink.pale)] {
                jeep.americasBlob(
                    color, [(left, top + 7), (left, top), (left + 10, top), (left + 10, top + 7)])
            }
            jeep.americasShape(
                ink.accent,
                [(-1, -17), (18, -17), (18, -13), (23, -13), (23, -16), (37, -15), (38, -5), (-1, -5)])
            jeep.americasLine(ink.deep, 1.1, [(22, -15), (20, -26), (3, -27)])
            jeep.americasBox(ink.deep, 18.6, -13, 4, 6)
            jeep.americasBox(ink.roof, -1, -7, 39, 2.4)
            jeep.americasOval(ink.pale, 34.6, -13.6, 3.4, 3.4)
            for wheel in [6.0, 31.0] {
                jeep.disc(CGPoint(x: wheel, y: -4), 4.6, ink.ground.mix(with: ink.deep, by: 0.6))
                jeep.disc(CGPoint(x: wheel, y: -4), 1.8, ink.stone)
            }
        }
    }

    enum NativeCostaRicaScene {
        static let volcano: NativeCountryDrawing = { context, ink in
            for (left, top, width) in [(143.0, 18.0, 12.0), (146.0, 12.0, 22.0), (156.0, 7.0, 34.0)] {
                context.americasPill(ink.haze, left, top, width, 8)
            }
            context.americasLand(ink.slope, [(28, 132), (56, 100), (78, 78), (92, 76), (112, 92), (150, 110)])
            context.americasShape(
                ink.mid,
                [
                    (60, 132), (92, 100), (114, 72), (132, 42), (141, 26), (147, 28), (153, 25), (162, 42), (182, 74),
                    (220, 116), (220, 132),
                ])
            context.americasShape(
                ink.ridge,
                [
                    (153, 25), (162, 42), (182, 74), (220, 116), (220, 132), (150, 132), (158, 104), (149, 80),
                    (154, 54),
                    (147, 28),
                ])
            for scar: NativeAmericasPoints in [
                [(144, 28), (138, 46), (128, 66), (124, 78), (134, 62), (142, 46)],
                [(148, 30), (147, 48), (140, 72), (142, 84), (149, 66), (151, 46)],
                [(152, 28), (160, 46), (170, 66), (176, 78), (166, 66), (156, 46)],
            ] { context.americasBlob(ink.slope, scar) }
        }

        static let forest: NativeCountryDrawing = { context, ink in
            let shade = ink.leaf.mix(with: ink.deep, by: 0.45)
            context.americasCanopy(
                shade,
                [
                    (60, 111, 14), (72, 106, 20), (90, 97, 22), (108, 99, 20), (124, 92, 24), (144, 96, 22),
                    (162, 89, 26),
                    (184, 92, 24), (206, 86, 30),
                ], floor: 116)
            context.americasShape(ink.mid, [(38, 132), (48, 116), (220, 116), (220, 132)])
            context.americasRipples(ink.pale, [(60, 119, 16), (96, 122, 18), (128, 118.6, 12)])
            context.americasLand(ink.leaf, [(132, 132), (142, 122), (152, 116), (170, 112), (196, 106), (220, 102)])
            for (center, top, width) in [
                (154.0, 114.0, 14.0), (168.0, 108.0, 18.0), (186.0, 105.0, 20.0), (207.0, 99.0, 24.0),
            ] {
                context.americasOval(ink.leaf, center - width / 2, top, width, width * 0.8)
            }
        }

        static let leaves: NativeCountryDrawing = { context, ink in
            let shade = ink.leaf.mix(with: ink.deep, by: 0.45)
            for (foot, tip, bend) in [
                (CGPoint(x: 190, y: 134), CGPoint(x: 166, y: 82), -9.0),
                (CGPoint(x: 198, y: 134), CGPoint(x: 204, y: 70), 9),
                (CGPoint(x: 194, y: 136), CGPoint(x: 150, y: 108), -8),
                (CGPoint(x: 200, y: 136), CGPoint(x: 226, y: 92), 9),
            ] {
                var blade = Path()
                let middle = CGPoint(x: (foot.x + tip.x) / 2, y: (foot.y + tip.y) / 2)
                blade.move(to: foot)
                blade.addQuadCurve(to: tip, control: CGPoint(x: middle.x + bend * 1.5, y: middle.y - 6))
                blade.addQuadCurve(to: foot, control: CGPoint(x: middle.x - bend * 1.5, y: middle.y + 6))
                context.fill(blade, with: .color(shade))
                context.americasLine(ink.leaf, 1.4, [(foot.x, foot.y), (tip.x, tip.y)])
            }
            context.americasBend(ink.leaf, 1.6, [(178, 134), (176, 112), (182, 90)])
            for step in 0..<5 {
                let top = 88 + Double(step) * 6.4, left = 181.4 - Double(step) * 1.1,
                    side = step.isMultiple(of: 2) ? 1.0 : -1
                context.americasShape(
                    step.isMultiple(of: 2) ? ink.accent : ink.roof,
                    [(left, top + 6), (left + side * 11, top - 3), (left + side * 4, top + 7), (left, top + 9)])
            }
            context.ground(ink)
        }

        static func morpho(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let place = CGPoint(x: 52 + 42 * travel, y: 90 - 32 * travel + 5 * sin(travel * 9))
            let wings = context.americasPlaced(place, scale: 0.95, turn: 18)
            let open = 0.45 + 0.55 * abs(cos((travel - 1) * 14))
            let glow = ink.mid.mix(with: ink.pale, by: 0.7)
            for side in [-1.0, 1] {
                let span = side * open
                wings.americasBlob(
                    ink.deep, [(0, 0), (span * 6, -13), (span * 19, -15), (span * 18, -3), (span * 8, 2)])
                wings.americasBlob(ink.deep, [(0, 0), (span * 12, -1), (span * 15, 8), (span * 9, 14), (span * 2, 8)])
                wings.americasBlob(
                    glow, [(0, 0), (span * 6, -9.4), (span * 14.4, -11), (span * 13.6, -3), (span * 6, 1)])
                wings.americasBlob(
                    glow, [(0, 1), (span * 9, 0.4), (span * 11.6, 7), (span * 7.4, 10.6), (span * 2, 6)])
                wings.americasOval(ink.pale, span * 13.4 - 0.8, -11.4, 1.6, 1.6)
            }
            wings.americasPill(ink.ground.mix(with: ink.deep, by: 0.6), -1, -7, 2, 15)
        }
    }

    enum NativeEcuadorScene {
        static let ocean: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 100, y: 42), radius: 13, ink)
            context.americasLand(ink.slope, [(56, 92), (84, 84), (106, 76), (130, 82), (160, 92)], floor: 92)
            context.fill(
                Path { path in
                    path.move(to: CGPoint(x: 22, y: 132))
                    path.addQuadCurve(to: CGPoint(x: 58, y: 88), control: CGPoint(x: 32, y: 92))
                    path.addLine(to: CGPoint(x: 220, y: 88))
                    path.addLine(to: CGPoint(x: 220, y: 132))
                }, with: .color(ink.mid))
            context.americasRipples(ink.pale, [(62, 95, 14), (96, 100, 18), (74, 106, 12), (118, 94, 12)])
        }

        static let pinnacle: NativeCountryDrawing = { context, ink in
            let rust = ink.roof.mix(with: ink.mid, by: 0.35)
            context.americasLand(
                ink.slope, [(150, 110), (172, 84), (192, 56), (204, 50), (212, 54), (220, 60)], floor: 112)
            context.americasLand(rust, [(178, 112), (188, 90), (200, 74), (220, 70)], floor: 112)
            context.americasShape(
                ink.ridge,
                [
                    (122, 106), (127, 88), (131, 76), (133, 58), (138, 40), (143, 22), (149, 14), (153, 26), (156, 44),
                    (162, 58), (163, 76), (170, 90), (176, 106),
                ])
            context.americasShape(
                ink.mid,
                [
                    (149, 14), (143, 22), (138, 40), (133, 58), (131, 76), (127, 88), (122, 106), (140, 106), (146, 84),
                    (143, 62), (149, 40),
                ])
            context.americasShape(ink.slope, [(138, 40), (133, 58), (131, 76), (136, 72), (138, 56)])
            context.americasBlob(
                ink.pale, [(100, 112), (124, 104), (150, 107), (178, 102), (226, 102), (226, 114), (150, 114)])
        }

        static let lava: NativeCountryDrawing = { context, ink in
            context.americasLand(
                ink.ridge, [(30, 132), (54, 119), (92, 113), (130, 115), (170, 108), (200, 108), (220, 104)])
            context.americasBend(ink.mid, 1.4, [(66, 123), (96, 118), (126, 121)])
            context.americasBend(ink.mid, 1.4, [(140, 124), (166, 116), (204, 119)])
            for (center, base, height) in [(186.0, 116.0, 40.0), (208.0, 120.0, 54.0)] {
                context.americasBox(ink.roof, center - 1.8, base - height * 0.6, 3.6, height * 0.6)
                for (side, drop, size) in [
                    (-9.0, 0.52, 10.0), (0.0, 0.56, 11.0), (9.0, 0.5, 10.0), (-12.0, 0.7, 9.0), (-3.0, 0.78, 10.0),
                    (7.0, 0.72, 10.0), (12.0, 0.66, 8.0), (2.0, 0.96, 8.0),
                ] {
                    context.americasOval(
                        side > 1 ? ink.leaf.mix(with: ink.deep, by: 0.3) : ink.leaf, center + side - size / 2,
                        base - height * drop - size, size, size * 1.25)
                }
            }
            context.ground(ink)
        }

        static func tortoise(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let body = context.americasPlaced(CGPoint(x: 62 + 46 * travel, y: 128))
            let skin = ink.accent.mix(with: ink.deep, by: 0.55), shell = ink.accent.mix(with: ink.deep, by: 0.2)
            for (index, foot) in [(-13.0), (-7.0), (10.0), (16.0)].enumerated() {
                let step = 2.4 * sin(travel * 26 + Double(index) * 1.6) * (1 - travel)
                body.americasShape(
                    skin, [(foot - 3, -10), (foot + 3.4, -10), (foot + 2.8 + step, 0), (foot - 3 + step, 0)])
            }
            body.americasBlob(
                skin, [(12, -8), (20, -10), (25, -20), (30, -24), (36, -22), (35, -18), (29, -17), (24, -6)])
            body.disc(CGPoint(x: 32, y: -21), 0.9, ink.pale)
            body.americasBlob(shell, [(-23, -5), (-20, -18), (-8, -29), (8, -29), (19, -20), (22, -6), (0, -5)])
            for plate: NativeAmericasPoints in [
                [(-7, -24), (0, -26), (7, -24), (6, -17), (-6, -17)], [(-16, -18), (-9, -23), (-8, -16), (-15, -12)],
                [(9, -23), (15, -18), (14, -12), (8, -16)], [(-13, -10), (-7, -14), (-1, -14), (-2, -8), (-12, -8)],
                [(1, -14), (7, -14), (12, -10), (11, -8), (2, -8)],
            ] { body.americasShape(ink.accent.mix(with: ink.pale, by: 0.25), plate) }
        }
    }
#endif
