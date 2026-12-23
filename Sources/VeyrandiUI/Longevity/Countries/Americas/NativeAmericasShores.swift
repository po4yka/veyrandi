#if os(iOS)
    import SwiftUI

    enum NativeFalklandsScene {
        static let hills: NativeCountryDrawing = { context, ink in
            context.cloud(74, 38, width: 46, ink)
            context.americasLand(
                ink.slope,
                [(22, 132), (54, 100), (84, 78), (112, 68), (138, 54), (162, 46), (184, 52), (204, 42), (220, 40)])
            for crag: NativeAmericasPoints in [
                [(134, 66), (138, 55), (143, 57), (148, 48), (154, 50), (158, 43), (165, 48), (170, 62)],
                [(184, 60), (188, 47), (194, 49), (200, 38), (207, 41), (213, 36), (220, 39), (220, 58)],
            ] { context.americasShape(ink.stone, crag) }
            context.americasLand(ink.mid, [(40, 132), (74, 108), (112, 100), (150, 92), (184, 82), (220, 84)])
        }

        static let settlement: NativeCountryDrawing = { context, ink in
            for (left, top, width) in [(162.0, 82.0, 36.0), (200.0, 90.0, 24.0)] {
                let front = CGRect(x: left, y: top, width: width, height: 24)
                let roof = left < 190 ? ink.roof : ink.leaf
                context.wall(front, ink)
                context.hip(front, height: 12, roof)
                context.windows(
                    CGRect(x: left + 2, y: top + 4, width: width - 4, height: 9), columns: 4, rows: 1, ink.deep)
                context.americasBox(ink.deep, left + width * 0.5 - 2, top + 13, 4, 11)
            }
            for left in [170.0, 186.0] {
                context.americasBox(ink.stone, left, 66, 4, 9)
                context.americasBox(ink.deep, left - 0.6, 65, 5.2, 1.6)
            }
            for (center, top, width) in [(156.0, 97.0, 14.0), (204.0, 104.0, 13.0), (148.0, 101.0, 11.0)] {
                context.americasOval(ink.accent.mix(with: ink.leaf, by: 0.25), center - width / 2, top, width, 12)
            }
            for (side, tone) in [(0.62, ink.ridge), (1.0, ink.pale)] {
                for wing in [-1.0, 1] {
                    context.americasBend(
                        tone, 2.6,
                        [
                            (122 + wing * 16 * side, 114), (122 + wing * 17 * side, 92), (122 + wing * 8 * side, 81),
                            (122, 75),
                        ])
                }
            }
        }

        static let shore: NativeCountryDrawing = { context, ink in
            context.americasLand(
                ink.ridge, [(24, 132), (52, 116), (94, 110), (140, 110), (180, 105), (220, 106)])
            context.americasLand(ink.pale, [(26, 132), (58, 124), (110, 122), (170, 121), (220, 119)])
            for (left, base, count) in [(60.0, 122.0, 5), (150.0, 118.0, 6), (208.0, 117.0, 6)] {
                for blade in 0..<count {
                    let offset = Double(blade) - Double(count - 1) / 2
                    context.americasShape(
                        ink.leaf,
                        [
                            (left + offset * 1.4 - 1.4, base), (left + offset * 4, base - 15 + abs(offset) * 3),
                            (left + offset * 1.4 + 1.4, base),
                        ])
                }
            }
            penguin(&context, ink, CGPoint(x: 184, y: 128), scale: 1.05, turn: 0)
            penguin(&context, ink, CGPoint(x: 197, y: 129), scale: 1.1, turn: 0)
            context.ground(ink)
        }

        private static func penguin(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, scale: Double, turn: Double
        ) {
            let bird = context.americasPlaced(foot, scale: scale, turn: turn)
            let coat = ink.ground.mix(with: ink.deep, by: 0.6)
            bird.americasBox(coat, -2.6, -2, 6.4, 2)
            bird.americasBlob(
                coat, [(-6, -1), (-6.4, -14), (-4, -23), (-3, -30), (2, -33), (5, -29), (4, -23), (6, -12), (4, -1)])
            bird.americasBlob(ink.pale, [(0, -2), (-1.4, -12), (1, -22), (4.6, -21), (6.6, -11), (4.4, -2)])
            bird.americasBlob(ink.accent, [(0, -24), (0, -28), (2.4, -27), (3.4, -20), (1.4, -20.6)])
            bird.americasShape(ink.accent, [(3.4, -29.4), (9.4, -27.6), (3.4, -27.4)])
            bird.americasBlob(ink.mid, [(-4.4, -20), (-1, -20), (-1.4, -10), (-4.6, -5), (-5, -12)])
        }

        static func penguins(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, seat) in [0.0, 13, 27].enumerated() {
                let sway = 7 * sin(travel * 34 + Double(index) * 1.9) * (1 - travel)
                penguin(
                    &context, ink, CGPoint(x: 52 + 50 * travel + seat, y: 129), scale: 0.9 + Double(index) * 0.06,
                    turn: sway)
            }
        }
    }

    enum NativeGuianaScene {
        static let forest: NativeCountryDrawing = { context, ink in
            context.americasCanopy(
                ink.slope,
                [
                    (62, 92, 24), (82, 84, 26), (102, 78, 28), (126, 74, 30), (150, 78, 28), (176, 72, 32),
                    (204, 70, 34),
                ], floor: 112)
            context.americasCanopy(
                ink.mid,
                [
                    (50, 104, 20), (68, 100, 22), (88, 96, 24), (110, 94, 24), (134, 92, 26), (160, 90, 32),
                    (190, 88, 30), (214, 90, 28),
                ], floor: 114)
        }

        static let kapok: NativeCountryDrawing = { context, ink in
            let shade = ink.leaf.mix(with: ink.deep, by: 0.4)
            context.americasShape(
                ink.stone,
                [
                    (126, 114), (136, 102), (140, 88), (141, 44), (151, 44), (152, 88), (157, 102), (168, 114),
                    (154, 114), (148, 104), (143, 114),
                ])
            context.americasShape(
                ink.mid, [(148, 44), (151, 44), (152, 88), (157, 102), (168, 114), (160, 114), (150, 100)])
            for branch: NativeAmericasPoints in [
                [(144, 56), (128, 44), (112, 38)], [(148, 54), (166, 42), (184, 36)],
                [(146, 50), (146, 38), (148, 26)],
            ] { context.americasBend(ink.stone, 3, branch) }
            for (left, top, width) in [
                (92.0, 30.0, 38.0), (112.0, 18.0, 42.0), (140.0, 12.0, 42.0), (164.0, 24.0, 38.0),
            ] { context.americasOval(ink.leaf, left, top, width, 18) }
            for (left, top, width) in [(98.0, 40.0, 30.0), (128.0, 28.0, 34.0), (160.0, 35.0, 32.0)] {
                context.americasOval(shade, left, top, width, 9)
            }
            context.palm(84, base: 114, height: 46, lean: -4, ink)
            context.palm(94, base: 114, height: 32, lean: 5, ink)
            context.americasCanopy(
                ink.leaf, [(74, 107, 14), (88, 104, 18), (104, 107, 16), (120, 104, 16)], floor: 114)
        }

        static let river: NativeCountryDrawing = { context, ink in
            context.water(top: 113, from: 20, ink)
            for post in [168.0, 180, 192, 204, 215] { context.americasBox(ink.deep, post, 88, 1.8, 34) }
            context.americasBox(ink.stone, 162, 107, 58, 3.4)
            context.americasBox(ink.ridge, 162, 110.4, 58, 1.4)
            context.americasShape(
                ink.accent.mix(with: ink.deep, by: 0.35), [(156, 92), (174, 66), (220, 64), (220, 92)])
            context.americasShape(
                ink.accent.mix(with: ink.pale, by: 0.3), [(156, 92), (174, 66), (200, 65), (190, 92)])
            for (left, top) in [(168.0, 75.0), (162.0, 83.5)] {
                context.americasBox(ink.roof, left, top, 220 - left, 1.2)
            }
            for (start, color) in [(171.0, ink.roof), (194.0, ink.pale)] {
                context.americasBend(color, 2.6, [(start, 95), (start + 9, 107), (start + 19, 95)])
            }
            context.ground(ink)
        }

        static func pirogue(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let boat = context.americasPlaced(CGPoint(x: 34 + 62 * travel, y: 125))
            boat.americasBox(ink.deep, 2, -9, 1.4, 12)
            boat.americasBox(ink.ridge, -1.4, -13, 6, 6)
            boat.americasShape(ink.stone, [(13, -7), (13, -12), (20, -12), (20, -7)])
            boat.americasShape(ink.pale, [(21.4, -6), (21.4, -10), (31, -10), (31, -6)])
            boat.americasShape(
                ink.accent,
                [(0, -8), (12, -5), (40, -5), (52, -9), (62, -17), (64, -15), (56, -4), (46, 1), (8, 1), (2, -2)])
            boat.americasShape(ink.roof, [(1, -4.4), (12, -2.2), (44, -2.2), (56, -5), (46, 1), (8, 1), (2, -2)])
            for step in 0..<4 {
                let left = 41 + Double(step) * 3.6, top = -3.4 - Double(step * step) * 0.75
                boat.americasShape(
                    ink.pale, [(left, top), (left + 2, top - 2), (left + 4, top - 0.8), (left + 2, top + 1.6)])
            }
        }
    }

    enum NativeGuatemalaScene {
        static let volcano: NativeCountryDrawing = { context, ink in
            context.americasShape(
                ink.slope,
                [
                    (18, 132), (52, 104), (84, 72), (106, 44), (120, 24), (126, 21), (133, 23), (140, 22), (154, 42),
                    (178, 74), (204, 98), (220, 108), (220, 132),
                ])
            context.americasShape(
                ink.mid,
                [
                    (133, 23), (140, 22), (154, 42), (178, 74), (204, 98), (220, 108), (220, 132), (106, 132),
                    (118, 96),
                    (116, 70), (132, 46),
                ])
            for (left, top, width) in [(76.0, 64.0, 34.0), (92.0, 44.0, 30.0)] {
                context.americasPill(ink.pale, left, top, width, 5)
                context.americasPill(ink.pale, left + 8, top - 3.4, width * 0.5, 6)
            }
        }

        static let arch: NativeCountryDrawing = { context, ink in
            let gold = ink.accent.mix(with: ink.pale, by: 0.3), dusk = ink.accent.mix(with: ink.mid, by: 0.35)
            var front = Path.box(116, 62, 70, 68)
            front = front.subtracting(.box(129, 100, 44, 34))
            front = front.subtracting(Path(ellipseIn: CGRect(x: 129, y: 78, width: 44, height: 44)))
            context.fill(front, with: .color(gold))
            context.americasBox(dusk, 178, 62, 8, 67)
            context.americasBox(ink.pale, 113, 60, 76, 3)
            context.americasBox(ink.pale, 116, 74, 70, 1.6)
            for index in 0..<7 { context.americasBox(ink.pale, 119 + Double(index) * 9.6, 65, 5, 7) }
            context.americasShape(gold, [(138, 60), (138, 44), (164, 44), (164, 60)])
            context.americasBox(dusk, 158, 44, 6, 16)
            context.americasBox(ink.pale, 136, 42, 30, 2.6)
            context.disc(CGPoint(x: 149, y: 52), 5, ink.pale)
            context.americasLine(ink.deep, 0.9, [(149, 48.8), (149, 52), (151.4, 53.4)])
            context.dome(151, base: 42, width: 18, height: 13, ink.roof)
            context.americasBox(ink.pale, 150, 24, 2, 6)
            for left in [130.0, 168.0] {
                context.americasBox(gold, left, 52, 4, 8)
                context.americasShape(ink.pale, [(left - 1, 52), (left + 2, 47), (left + 5, 52)])
            }
        }

        static let street: NativeCountryDrawing = { context, ink in
            for (left, top, width) in [(78.0, 96.0, 38.0), (186.0, 88.0, 40.0)] {
                let color = left < 100 ? ink.roof.mix(with: ink.pale, by: 0.3) : ink.pale
                context.americasBox(color, left, top, width, 132 - top)
                context.americasShape(
                    ink.roof,
                    [(left - 3, top + 1), (left + 2, top - 7), (left + width, top - 7), (left + width, top + 1)])
                for step in 0..<Int(width / 4) {
                    context.americasBox(
                        ink.roof.mix(with: ink.deep, by: 0.3), left + 1 + Double(step) * 4, top - 7, 1, 7)
                }
                for step in 0..<3 {
                    context.americasBox(ink.deep, left + 5 + Double(step) * 11, top + 9, 5.6, 12)
                    context.americasBox(ink.stone, left + 4 + Double(step) * 11, top + 21, 7.6, 1.6)
                }
            }
            context.americasLand(ink.ridge, [(34, 132), (60, 126.6), (100, 125), (220, 125)])
            context.ground(ink)
        }

        static func bus(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let bus = context.americasPlaced(CGPoint(x: 44 + 68 * travel, y: 128))
            for (left, top, color) in [(5.0, -31.0, ink.leaf), (14.0, -33.0, ink.pale), (24.0, -30.6, ink.roof)] {
                bus.americasBox(color, left, top, 8, -26 - top)
            }
            bus.americasBox(ink.deep, 2, -27, 34, 1.4)
            bus.americasBox(ink.accent, 0, -25, 39, 20)
            bus.americasShape(ink.accent, [(39, -15), (49, -13.4), (50, -5), (39, -5)])
            bus.windows(CGRect(x: 1, y: -24, width: 37, height: 10), columns: 6, rows: 1, ink.deep)
            bus.americasBox(ink.pale, 0, -13, 39, 1.6)
            bus.americasBox(ink.leaf, 0, -10.6, 49.4, 2.4)
            bus.americasBox(ink.roof, 0, -7, 50, 2.4)
            bus.americasBox(ink.pale, 48.6, -12, 2.4, 6)
            for wheel in [9.0, 41.0] {
                bus.disc(CGPoint(x: wheel, y: -4), 4.2, ink.ground.mix(with: ink.deep, by: 0.6))
                bus.disc(CGPoint(x: wheel, y: -4), 1.6, ink.stone)
            }
        }
    }
#endif
