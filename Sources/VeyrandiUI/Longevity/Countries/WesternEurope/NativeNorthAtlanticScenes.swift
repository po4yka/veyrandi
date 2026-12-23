#if os(iOS)
    import SwiftUI

    enum NativeIcelandScene {
        static let mountain: NativeCountryDrawing = { context, ink in
            context.fill(.hill(150...290, peak: CGPoint(x: 220, y: 66)), with: .color(ink.stone))
            context.westernEuropeShape(ink.mid, [(20, 132), (40, 106), (220, 106), (220, 132)])
            let outline = Path.polygon([
                (80, 110), (96, 94), (106, 78), (113, 60), (118, 42), (125, 27), (132, 17), (139, 19), (145, 31),
                (151, 47), (160, 66), (172, 84), (188, 98), (206, 110),
            ])
            context.fill(outline, with: .color(ink.mid))
            var inner = context
            inner.clip(to: outline)
            inner.westernEuropeShape(
                ink.ridge, [(134, 10), (210, 100), (210, 112), (150, 112), (142, 84), (147, 62), (137, 40)])
            for (top, height) in [(30.0, 1.6), (39.0, 2.0), (49.0, 2.4), (60.0, 2.6), (71.0, 2.6)] {
                inner.westernEuropeShape(
                    ink.slope,
                    [
                        (90, top + 5), (136, top), (190, top + 9), (190, top + 9 + height), (136, top + height),
                        (90, top + 5 + height),
                    ])
            }
            inner.westernEuropeShape(
                ink.pale, [(122, 10), (142, 10), (146, 34), (139, 28), (134, 36), (129, 27), (120, 40)])
            inner.westernEuropeShape(
                ink.leaf,
                [
                    (70, 112), (92, 92), (104, 88), (112, 80), (124, 90), (134, 82), (146, 92), (158, 80), (170, 88),
                    (190, 94), (210, 112),
                ])
        }

        static let falls: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(
                ink.leaf,
                [
                    (106, 132), (114, 112), (124, 104), (146, 101), (172, 98), (198, 93), (220, 90), (220, 132),
                ])
            context.westernEuropeShape(
                ink.mid, [(150, 107), (170, 101), (220, 96), (220, 101), (190, 104), (198, 107)])
            context.westernEuropeShape(
                ink.ridge, [(112, 132), (117, 113), (124, 107), (206, 107), (220, 105), (220, 132)])
            for (left, width) in [(130.0, 11.0), (149.0, 19.0), (177.0, 13.0)] {
                context.fill(.box(left, 106, width, 19), with: .color(ink.pale))
                for (index, part) in stride(from: 2.0, to: width - 1, by: 3.4).enumerated() {
                    let drop = [2.0, 7.0, 4.0][index % 3]
                    context.fill(.box(left + part, 106 + drop, 1.2, 14 - drop), with: .color(ink.slope))
                }
            }
            for (left, top, width) in [
                (143.0, 111.0, 4.0), (170.0, 114.0, 5.0), (193.0, 111.0, 16.0), (199.0, 117.0, 18.0),
                (120.0, 115.0, 8.0),
            ] {
                context.fill(.box(left, top, width, 1.4), with: .color(ink.mid))
            }
            context.westernEuropeShape(ink.mid, [(104, 132), (118, 122), (196, 122), (212, 132)])
            for (center, width) in [(135.5, 22.0), (158.5, 32.0), (183.5, 24.0)] {
                context.fill(
                    Path(ellipseIn: CGRect(x: center - width / 2, y: 120.6, width: width, height: 5)),
                    with: .color(ink.pale))
            }
        }

        static let moss: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(
                ink.leaf, [(20, 132), (34, 125), (60, 121), (96, 122), (116, 127), (126, 132)])
            for (left, width) in [(100.0, 13.0), (198.0, 13.0), (208.0, 14.0)] {
                context.westernEuropeCurve(
                    ink.ridge,
                    [(left, 131), (left + width * 0.2, 126), (left + width * 0.6, 125), (left + width, 131)])
            }
            context.ground(ink)
        }

        static func horse(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            let pace = travel * 12 * .pi
            local.translateBy(x: 34 + 52 * travel, y: 128.6 - abs(sin(pace)) * 1.4)
            let coat = ink.westernEuropeBrown, dark = ink.westernEuropeTar, mane = ink.westernEuropeSand
            let swing = cos(pace) * 1.1
            local.westernEuropeLegs(dark, [8, 25], from: -13, width: 2.6, swing: -swing)
            local.westernEuropeCurve(mane, [(5, -21), (-1, -20), (-6, -13), (-7, -6), (-2, -8), (2, -13), (6, -16)])
            local.westernEuropeCurve(
                coat,
                [(3, -20), (10, -22), (19, -21), (26, -23), (29.4, -17), (25, -11), (15, -10.4), (6, -11), (2.4, -15)])
            local.westernEuropeLegs(coat, [5.6, 10, 23, 27], from: -13, width: 2.6, swing: swing)
            local.westernEuropeCurve(
                coat,
                [
                    (20, -21), (26, -28), (31, -33), (35, -32.6), (41.6, -26), (41, -23.4), (37, -23.4), (33.6, -25),
                    (31, -18), (26, -14),
                ])
            local.westernEuropeCurve(
                mane, [(17, -21), (21, -28), (28, -34.6), (33.6, -34), (31, -29.6), (28, -25), (26, -19), (21, -19)])
            local.westernEuropeShape(coat, [(31, -32.6), (32.4, -36.6), (34.4, -32.4)])
            local.disc(CGPoint(x: 36, y: -28.8), 0.8, ink.deep)
        }
    }

    enum NativeFaroeScene {
        static let stacks: NativeCountryDrawing = { context, ink in
            let peaks: [(Double, Double)] = [
                (90, 112), (100, 94), (110, 82), (119, 66), (124, 71), (131, 51), (136, 58), (143, 38), (147, 45),
                (154, 26), (159, 39), (165, 35), (172, 54), (182, 66), (192, 88), (208, 112),
            ]
            context.westernEuropeShape(ink.mid, peaks)
            for shape: [(Double, Double)] in [
                [(119, 66), (124, 71), (126, 82), (120, 78)],
                [(131, 51), (136, 58), (138, 78), (133, 70)],
                [(143, 38), (147, 45), (150, 72), (145, 62)],
                [
                    (154, 26), (159, 39), (165, 35), (172, 54), (182, 66), (192, 88), (208, 112), (164, 112), (158, 88),
                    (163, 66), (156, 50),
                ],
            ] {
                context.westernEuropeShape(ink.ridge, shape)
            }
            context.westernEuropeShape(
                ink.leaf,
                [
                    (92, 112), (100, 92), (107, 82), (112, 92), (120, 88), (128, 97), (138, 91), (148, 99), (158, 92),
                    (170, 98), (182, 90), (190, 88), (204, 112),
                ])
            var arch = Path.polygon([(56, 114), (60, 92), (68, 78), (76, 74), (82, 82), (84, 96), (90, 114)])
            arch.addEllipse(in: CGRect(x: 67, y: 95, width: 10, height: 30))
            context.fill(arch, with: .color(ink.slope), style: FillStyle(eoFill: true))
            context.westernEuropeShape(
                ink.mid, [(76, 74), (82, 82), (84, 96), (90, 114), (81, 114), (78, 96), (78, 84)])
            context.westernEuropeShape(ink.leaf, [(66, 81.4), (76, 74), (81, 80.6), (74, 79)])
        }

        static let village: NativeCountryDrawing = { context, ink in
            context.water(top: 110, from: 22, ink)
            var field = Path()
            field.move(to: CGPoint(x: 92, y: 132))
            field.addQuadCurve(to: CGPoint(x: 220, y: 100), control: CGPoint(x: 140, y: 108))
            field.addLine(to: CGPoint(x: 220, y: 132))
            context.fill(field, with: .color(ink.westernEuropeMeadow))
            house(&context, ink, CGRect(x: 124, y: 106, width: 24, height: 17), wall: ink.roof)
            house(&context, ink, CGRect(x: 190, y: 90, width: 26, height: 20), wall: ink.pale)
            house(&context, ink, CGRect(x: 156, y: 98, width: 28, height: 24), wall: ink.deep)
        }

        private static func house(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect, wall: Color
        ) {
            context.fill(Path(frame), with: .color(wall))
            context.fill(.box(frame.minX, frame.maxY - 3.4, frame.width, 4.4), with: .color(ink.stone))
            context.fill(.box(frame.minX + 5, frame.minY - 14, 4, 8), with: .color(ink.stone))
            context.westernEuropeShape(
                ink.leaf,
                [
                    (frame.minX - 3, frame.minY + 1), (frame.minX + 3, frame.minY - 9),
                    (frame.maxX - 3, frame.minY - 9),
                    (frame.maxX + 3, frame.minY + 1),
                ])
            context.fill(.box(frame.minX - 2.6, frame.minY + 0.4, frame.width + 5.2, 1.4), with: .color(ink.stone))
            for part in [0.12, 0.42, 0.72] {
                let left = frame.minX + frame.width * part
                context.fill(.box(left, frame.minY + 4.6, 4.6, 5.4), with: .color(ink.pale))
                context.fill(.box(left + 0.9, frame.minY + 5.5, 2.8, 3.6), with: .color(ink.mid))
            }
        }

        static let grass: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(
                ink.leaf, [(86, 132), (104, 126), (140, 123), (180, 125), (220, 118), (220, 132)])
            for index in 0..<9 {
                let left = 150 + Double(index) * 8
                context.westernEuropePlate(
                    CGRect(x: left, y: 124, width: 7, height: 4.4), cut: 1.0, index % 2 == 0 ? ink.stone : ink.slope)
            }
            context.ground(ink)
        }

        static func puffin(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 34 + 60 * travel, y: 96 - 54 * travel + sin(travel * 9) * 2)
            local.rotate(by: .degrees(-14))
            let beat = sin(travel * 30)
            local.westernEuropeShape(ink.accent, [(-9, 1.6), (-14.4, 3.6), (-14, 1), (-9.6, 0)])
            local.westernEuropeCurve(
                ink.stone, [(-10, 0.6), (-2, 0.4), (8, -2), (10, 1.4), (4, 4.8), (-4, 4.4)])
            local.westernEuropeCurve(
                ink.deep, [(-12.6, -0.6), (-6, -3.6), (3, -4.6), (9, -5), (10, -1.4), (2, 1), (-7, 1.6)])
            local.disc(CGPoint(x: 10, y: -2.4), 4.2, ink.deep)
            local.disc(CGPoint(x: 11.2, y: -2), 3.1, ink.pale)
            local.disc(CGPoint(x: 11.6, y: -2.8), 0.8, ink.deep)
            local.westernEuropeShape(ink.accent, [(13.4, -5), (18.6, -0.8), (13.8, 1.4)])
            local.westernEuropeShape(ink.roof, [(16, -3), (18.6, -0.8), (15.8, 0.6)])
            local.westernEuropeCurve(
                ink.ridge, [(4, -3), (0, -8 - 6 * beat), (-7, -13 - 8 * beat), (-7.6, -6 - 4 * beat), (-4, -1)])
        }
    }

    enum NativeGreenlandScene {
        static let mountain: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(
                ink.stone, [(66, 118), (84, 96), (98, 88), (112, 76), (132, 86), (150, 118)])
            context.westernEuropeShape(
                ink.slope,
                [
                    (90, 118), (108, 94), (120, 74), (132, 50), (141, 34), (148, 18), (154, 24), (160, 42), (167, 36),
                    (176, 50), (188, 68), (204, 84), (220, 94), (220, 118),
                ])
            context.westernEuropeShape(
                ink.mid,
                [
                    (148, 18), (154, 24), (160, 42), (167, 36), (176, 50), (188, 68), (204, 84), (220, 94), (220, 118),
                    (150, 118), (156, 92), (148, 70), (152, 46),
                ])
            context.westernEuropeShape(
                ink.pale,
                [
                    (132, 50), (141, 34), (148, 18), (154, 24), (160, 42), (167, 36), (176, 50), (182, 60), (174, 58),
                    (168, 66), (162, 54), (156, 60), (150, 44), (144, 56), (138, 50), (130, 64), (124, 66),
                ])
            for shape: [(Double, Double)] in [
                [(120, 86), (128, 72), (130, 84), (124, 100), (118, 104)]
            ] {
                context.westernEuropeShape(ink.pale, shape)
            }
        }

        static let icebergs: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(
                ink.pale,
                [
                    (54, 122), (58, 104), (66, 96), (72, 80), (80, 84), (86, 66), (96, 62), (104, 74), (110, 92),
                    (120, 98), (126, 122),
                ])
            context.westernEuropeShape(
                ink.stone, [(96, 62), (104, 74), (110, 92), (120, 98), (126, 122), (98, 122), (94, 98), (100, 82)])
            context.westernEuropeShape(ink.stone, [(72, 80), (80, 84), (78, 104), (84, 122), (70, 122), (74, 100)])
            context.westernEuropeShape(ink.slope, [(104, 122), (108, 104), (116, 104), (120, 122)])
            context.westernEuropeShape(ink.haze, [(54, 122), (58, 104), (66, 96), (64, 112), (68, 122)])
            context.westernEuropeShape(ink.pale, [(128, 122), (131, 108), (138, 102), (146, 106), (152, 122)])
            context.westernEuropeShape(ink.stone, [(138, 102), (146, 106), (152, 122), (140, 122)])
        }

        static let village: NativeCountryDrawing = { context, ink in
            context.water(top: 117, from: 20, ink)
            context.westernEuropeShape(
                ink.ridge,
                [
                    (134, 132), (142, 123), (152, 120), (158, 113), (176, 111), (184, 104), (200, 102), (208, 95),
                    (220, 93), (220, 132),
                ])
            context.westernEuropeShape(ink.mid, [(152, 120), (158, 113), (176, 111), (170, 120), (160, 126)])
            context.westernEuropeShape(ink.mid, [(184, 104), (200, 102), (196, 114), (186, 116)])
            for (index, place) in [(156.0, 98.0), (204.0, 78.0), (181.0, 88.0), (196.0, 106.0)].enumerated() {
                let wall = [ink.accent, ink.leaf, ink.roof, ink.westernEuropeSand][index]
                let frame = CGRect(x: place.0, y: place.1, width: 16, height: 18)
                context.westernEuropeTower(frame, light: wall, shade: wall.mix(with: ink.deep, by: 0.2))
                context.westernEuropeShape(
                    wall, [(frame.minX, frame.minY), (frame.midX, frame.minY - 9), (frame.maxX, frame.minY)])
                context.westernEuropeLine(
                    ink.deep, 1.8,
                    [
                        (frame.minX - 1.6, frame.minY + 1), (frame.midX, frame.minY - 9.6),
                        (frame.maxX + 1.6, frame.minY + 1),
                    ])
                for left in [2.6, 9.4] {
                    context.fill(.box(frame.minX + left, frame.minY + 4, 4, 5), with: .color(ink.pale))
                }
                context.fill(.box(frame.minX, frame.maxY - 2.6, 16, 2.6), with: .color(ink.stone))
            }
            context.ground(ink)
        }

        static func whale(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.clip(to: .box(0, 0, 220, 124))
            local.translateBy(x: 52 + 36 * travel, y: 122 + sin(travel * 9) * 1.6)
            local.rotate(by: .degrees(3 * cos(travel * 9)))
            for (reach, rise) in [(-6.0, -23.0), (0.0, -27.0), (6.0, -23.0)] {
                var jet = Path()
                jet.move(to: CGPoint(x: 28, y: -11))
                jet.addQuadCurve(to: CGPoint(x: 28 + reach, y: rise), control: CGPoint(x: 28 + reach * 0.2, y: rise))
                local.stroke(jet, with: .color(ink.ridge), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
            }
            local.westernEuropeCurve(
                ink.deep,
                [
                    (-12, -9), (-4, -5), (6, -9), (18, -11.6), (31, -11), (40, -6), (43, 1), (36, 7), (10, 8), (-4, 3),
                    (-12, -4),
                ])
            local.westernEuropeCurve(ink.stone, [(43, 0), (34, -1), (24, 2), (16, 8), (38, 8)])
            local.westernEuropeShape(ink.deep, [(5, -8), (9, -14), (14, -10)])
            local.westernEuropeCurve(
                ink.deep, [(-10, -7), (-13, -15), (-22, -20), (-19, -13), (-15, -9), (-20, -8), (-24, -3), (-14, -4)])
            local.disc(CGPoint(x: 34, y: -3.6), 1, ink.pale)
        }
    }
#endif
