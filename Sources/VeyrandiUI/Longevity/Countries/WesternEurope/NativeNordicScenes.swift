#if os(iOS)
    import SwiftUI

    enum NativeNorwayScene {
        static let fjord: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(
                ink.stone, [(52, 120), (68, 100), (82, 90), (92, 72), (102, 64), (110, 74), (122, 94), (136, 120)])
            context.westernEuropeShape(
                ink.pale, [(82, 90), (92, 72), (102, 64), (110, 74), (104, 78), (98, 74), (92, 84)])
            context.westernEuropeShape(
                ink.mid,
                [
                    (120, 120), (132, 98), (138, 72), (150, 54), (160, 32), (170, 26), (182, 10), (194, 18), (206, 14),
                    (220, 24), (220, 120),
                ])
            context.westernEuropeShape(
                ink.slope,
                [
                    (120, 120), (132, 98), (138, 72), (150, 54), (160, 32), (170, 26), (182, 10), (178, 36), (164, 54),
                    (162, 82), (150, 120),
                ])
            context.westernEuropeShape(
                ink.pale,
                [
                    (150, 54), (160, 32), (170, 26), (182, 10), (194, 18), (206, 14), (220, 24), (220, 36), (210, 28),
                    (202, 38), (192, 28), (184, 34), (178, 46), (170, 38), (162, 52), (156, 48),
                ])
            for (left, top, height) in [(142.0, 74.0, 46.0), (147.0, 66.0, 54.0), (153.0, 70.0, 50.0)] {
                context.fill(.box(left, top, 1.3, height), with: .color(ink.pale))
            }
        }

        static let church: NativeCountryDrawing = { context, ink in
            let wall = ink.westernEuropeBrown, roof = ink.westernEuropeTar
            context.fill(.box(150, 106, 60, 16), with: .color(wall))
            context.arches(CGRect(x: 151, y: 109, width: 58, height: 13), count: 9, ink.deep)
            context.westernEuropeShape(roof, [(144, 107), (152, 96), (208, 96), (216, 107)])
            context.fill(.box(159, 88, 42, 9), with: .color(wall))
            context.westernEuropeShape(roof, [(153, 89), (161, 76), (199, 76), (207, 89)])
            context.fill(.box(166, 66, 28, 11), with: .color(wall))
            context.westernEuropeShape(roof, [(160, 70), (180, 42), (200, 70)])
            context.westernEuropeShape(wall, [(167, 69), (180, 50), (193, 69)])
            context.westernEuropeShape(roof, [(168, 107), (180, 88), (192, 107)])
            context.westernEuropeShape(wall, [(172, 107), (180, 94), (188, 107)])
            context.fill(.box(172, 106, 16, 16), with: .color(wall))
            context.arches(CGRect(x: 174, y: 107, width: 12, height: 15), count: 1, ink.deep)
            context.arches(CGRect(x: 175, y: 58, width: 10, height: 9), count: 1, ink.deep)
            context.fill(.box(174, 36, 12, 12), with: .color(wall))
            context.westernEuropeShape(roof, [(170, 38), (180, 28), (190, 38)])
            context.fill(.box(177, 24, 6, 7), with: .color(wall))
            context.westernEuropeShape(roof, [(174.4, 26), (180, 8), (185.6, 26)])
            for (left, right, top) in [(160.0, 200.0, 70.0), (153.0, 207.0, 89.0), (144.0, 216.0, 107.0)] {
                context.westernEuropeLine(roof, 1.5, [(left + 2, top - 1), (left - 2, top - 3), (left - 2, top - 6)])
                context.westernEuropeLine(
                    roof, 1.5, [(right - 2, top - 1), (right + 2, top - 3), (right + 2, top - 6)])
            }
            for (left, top, width) in [(155.0, 83.0, 50.0), (148.0, 102.0, 21.0), (191.0, 102.0, 21.0)] {
                context.fill(.box(left, top, width, 1), with: .color(wall))
            }
        }

        static let shore: NativeCountryDrawing = { context, ink in
            context.water(top: 116, from: 20, ink)
            var field = Path()
            field.move(to: CGPoint(x: 104, y: 132))
            field.addQuadCurve(to: CGPoint(x: 160, y: 119), control: CGPoint(x: 124, y: 119))
            field.addLine(to: CGPoint(x: 220, y: 119))
            field.addLine(to: CGPoint(x: 220, y: 132))
            context.fill(field, with: .color(ink.leaf))
            for (center, base, height) in [(128.0, 124.0, 24.0), (138.0, 122.0, 31.0), (217.0, 126.0, 30.0)] {
                context.conifer(center, base: base, height: height, ink)
            }
            context.ground(ink)
        }

        static func longship(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 34 + 44 * travel, y: 127 + sin(travel * 14) * 0.8)
            local.westernEuropeLine(ink.westernEuropeTar, 1.4, [(23, -6), (23, -41)])
            var sail = Path()
            sail.move(to: CGPoint(x: 9, y: -38))
            sail.addLine(to: CGPoint(x: 37, y: -38))
            sail.addQuadCurve(to: CGPoint(x: 36, y: -14), control: CGPoint(x: 42, y: -26))
            sail.addQuadCurve(to: CGPoint(x: 10, y: -14), control: CGPoint(x: 24, y: -10))
            sail.addQuadCurve(to: CGPoint(x: 9, y: -38), control: CGPoint(x: 15, y: -26))
            local.fill(sail, with: .color(ink.pale))
            var stripes = local
            stripes.clip(to: sail)
            for index in 0..<4 {
                stripes.fill(.box(8.4 + Double(index) * 8.6, -39, 4.4, 30), with: .color(ink.roof))
            }
            local.fill(.box(7, -39, 32, 1.4), with: .color(ink.westernEuropeTar))
            let hull = ink.westernEuropeBrown
            local.westernEuropeCurve(
                hull,
                [
                    (0, -22), (3.4, -13), (9, -8), (23, -6.4), (37, -8), (43, -13), (46, -23), (48.4, -22), (47, -11),
                    (41, -2.4), (32, 0), (14, 0), (5, -2.6), (-0.6, -12), (-2.4, -20),
                ])
            local.westernEuropeLine(ink.accent, 1.1, [(6, -7), (14, -4), (23, -3.2), (32, -4), (40, -7)])
            local.westernEuropeCurve(ink.accent, [(45.4, -23), (47, -27), (51.6, -26), (52, -24), (49, -22.6)])
            local.disc(CGPoint(x: -1, y: -22.4), 2, ink.accent)
        }
    }

    enum NativeSwedenScene {
        static let gate: NativeCountryDrawing = { context, ink in
            var ridge = Path()
            ridge.move(to: CGPoint(x: 30, y: 132))
            ridge.addLines(
                [(30.0, 132.0), (56.0, 106.0), (78.0, 74.0), (94.0, 54.0), (106.0, 44.0), (118.0, 46.0)].map {
                    CGPoint(x: $0.0, y: $0.1)
                })
            ridge.addCurve(
                to: CGPoint(x: 162, y: 50), control1: CGPoint(x: 130, y: 98), control2: CGPoint(x: 146, y: 98))
            for point in [(172.0, 38.0), (184.0, 34.0), (198.0, 44.0), (210.0, 60.0), (220.0, 68.0), (220.0, 132.0)] {
                ridge.addLine(to: CGPoint(x: point.0, y: point.1))
            }
            context.fill(.hill(90...190, peak: CGPoint(x: 142, y: 42)), with: .color(ink.stone))
            context.fill(ridge, with: .color(ink.slope))
            var inner = context
            inner.clip(to: ridge)
            inner.westernEuropeShape(ink.mid, [(110, 40), (124, 40), (132, 90), (146, 132), (112, 132), (118, 92)])
            inner.westernEuropeShape(ink.mid, [(184, 30), (224, 60), (220, 132), (186, 132), (192, 84), (180, 58)])
            for shape: [(Double, Double)] in [
                [(94, 54), (106, 44), (118, 46), (122, 58), (114, 54), (108, 62), (102, 54), (92, 66)],
                [(162, 50), (172, 38), (184, 34), (198, 44), (206, 54), (194, 50), (188, 58), (178, 46), (168, 56)],
            ] {
                inner.westernEuropeShape(ink.pale, shape)
            }
        }

        static let cottage: NativeCountryDrawing = { context, ink in
            context.water(top: 106, from: 34, ink)
            let red = ink.roof, shade = ink.roof.mix(with: ink.deep, by: 0.22)
            for (center, height) in [(142.0, 30.0), (150.0, 36.0), (212.0, 38.0)] {
                context.conifer(center, base: 118, height: height, ink)
            }
            context.westernEuropeTower(CGRect(x: 160, y: 88, width: 46, height: 32), light: red, shade: shade)
            for left in [160.0, 187.0, 204.4] { context.fill(.box(left, 88, 1.6, 32), with: .color(ink.pale)) }
            context.fill(.box(170, 62, 6, 12), with: .color(ink.stone))
            context.westernEuropeShape(ink.ridge, [(155, 89), (163, 70), (203, 70), (211, 89)])
            context.fill(.box(155, 88, 56, 1.6), with: .color(ink.pale))
            for left in [164.0, 191.5, 198.5] {
                context.fill(.box(left, 95, 6, 9), with: .color(ink.pale))
                context.fill(.box(left + 1, 96, 4, 3), with: .color(ink.deep))
                context.fill(.box(left + 1, 100, 4, 3), with: .color(ink.deep))
            }
            context.fill(.box(173, 97, 13, 23), with: .color(ink.pale))
            context.westernEuropeShape(ink.ridge, [(170.6, 97), (179.5, 87), (188.4, 97)])
            context.westernEuropeShape(ink.pale, [(174, 96.4), (179.5, 90), (185, 96.4)])
            context.fill(.box(177, 103, 5, 17), with: .color(ink.deep))
        }

        static let meadow: NativeCountryDrawing = { context, ink in
            var field = Path()
            field.move(to: CGPoint(x: 16, y: 132))
            field.addQuadCurve(to: CGPoint(x: 136, y: 118), control: CGPoint(x: 64, y: 118))
            field.addLine(to: CGPoint(x: 220, y: 116))
            field.addLine(to: CGPoint(x: 220, y: 132))
            context.fill(field, with: .color(ink.leaf))
            for (center, height) in [(148.0, 40.0), (215.0, 46.0)] {
                context.fill(.box(center - 1.1, 128 - height * 0.6, 2.4, height * 0.6), with: .color(ink.pale))
                for mark in 0..<4 {
                    context.fill(
                        .box(center - 1.1 + Double(mark % 2), 126 - Double(mark) * 4.4, 1.4, 1), with: .color(ink.deep))
                }
                context.westernEuropeCurve(
                    ink.westernEuropeMeadow,
                    [
                        (center, 128 - height), (center + 7, 128 - height * 0.72), (center + 5, 128 - height * 0.42),
                        (center - 5, 128 - height * 0.42), (center - 7, 128 - height * 0.72),
                    ])
            }
            context.ground(ink)
        }

        static func moose(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 34 + 58 * travel, y: 129)
            let coat = ink.westernEuropeBrown, dark = ink.westernEuropeTar, swing = sin(travel * 10 * .pi) * 0.8
            local.westernEuropeLegs(dark, [7, 25], from: -16, width: 2.4, swing: -swing)
            local.westernEuropeCurve(
                coat,
                [
                    (1, -21), (7, -25), (16, -27), (24, -30), (29, -26), (28, -18), (22, -14), (13, -14.6), (4, -15),
                ])
            local.westernEuropeLegs(coat, [4.6, 9, 22.6, 27], from: -16, width: 2.4, swing: swing)
            let horn = ink.westernEuropeSand
            local.westernEuropeCurve(
                horn,
                [(32, -31), (27, -35), (22, -41), (27, -40), (29, -43), (32, -40), (35, -42), (36, -36), (35, -31)])
            local.westernEuropeCurve(
                coat,
                [
                    (24, -29), (31, -32.6), (37, -32), (44, -25), (45, -21.6), (41, -20.6), (36, -23), (31, -22),
                    (27, -19),
                ])
            local.westernEuropeShape(dark, [(31, -22.4), (32.6, -15.6), (35, -22.8)])
            local.westernEuropeShape(dark, [(32, -31.6), (27, -32.6), (30.4, -29)])
            local.disc(CGPoint(x: 37, y: -28), 0.8, ink.pale)
        }
    }

    enum NativeFinlandScene {
        static let square: NativeCountryDrawing = { context, ink in
            let sand = ink.westernEuropeSand
            context.cloud(74, 48, width: 26, ink)
            for (left, top, width) in [(58.0, 90.0, 52.0), (200.0, 84.0, 20.0)] {
                context.fill(.box(left, top, width, 118 - top), with: .color(sand))
                context.westernEuropeShape(
                    ink.ridge,
                    [(left - 2, top), (left + 3, top - 6), (left + width - 3, top - 6), (left + width + 2, top)])
                context.fill(.box(left, top + 13, width, 1.2), with: .color(ink.pale))
                for index in 0..<Int(width / 6.4) {
                    let place = left + 2.4 + Double(index) * 6.4
                    context.westernEuropeBoxes(
                        ink.mid,
                        [
                            CGRect(x: place, y: top + 4, width: 3, height: 6),
                            CGRect(x: place, y: top + 17, width: 3, height: 7),
                        ])
                }
            }
        }

        static let cathedral: NativeCountryDrawing = { context, ink in
            context.westernEuropeTower(CGRect(x: 118, y: 74, width: 80, height: 26), light: ink.pale, shade: ink.stone)
            for left in [116.0, 186.0] {
                context.westernEuropeTower(
                    CGRect(x: left, y: 58, width: 14, height: 42), light: ink.pale, shade: ink.stone)
                context.arches(CGRect(x: left + 3, y: 62, width: 8, height: 9), count: 2, ink.ridge)
                context.arches(CGRect(x: left + 3, y: 79, width: 8, height: 14), count: 1, ink.ridge)
                context.fill(.box(left - 1, 57, 16, 1.8), with: .color(ink.mid))
                context.dome(left + 7, base: 57, width: 14, height: 11, ink.leaf)
                context.disc(CGPoint(x: left + 7, y: 44.6), 1.4, ink.accent)
            }
            context.arches(CGRect(x: 175, y: 80, width: 10, height: 13), count: 2, ink.ridge)
            context.arches(CGRect(x: 131, y: 80, width: 10, height: 13), count: 2, ink.ridge)
            context.fill(.box(141, 70, 34, 30), with: .color(ink.ridge))
            for index in 0..<6 {
                context.fill(.box(141 + Double(index) * 6, 70, 3.6, 30), with: .color(ink.pale))
            }
            context.fill(.box(138.6, 66, 39, 4.4), with: .color(ink.pale))
            context.fill(.box(138.6, 70, 39, 1.2), with: .color(ink.mid))
            context.westernEuropeShape(ink.pale, [(136.6, 66), (158, 55), (179.4, 66)])
            context.westernEuropeShape(ink.stone, [(144, 64.4), (158, 57.6), (172, 64.4)])
            context.westernEuropeTower(CGRect(x: 145, y: 40, width: 26, height: 16), light: ink.pale, shade: ink.stone)
            context.arches(CGRect(x: 146, y: 43, width: 24, height: 11), count: 5, ink.ridge)
            context.fill(.box(143.6, 38.6, 28.8, 2), with: .color(ink.mid))
            context.dome(158, base: 38.6, width: 28, height: 20, ink.leaf)
            context.fill(.box(155.4, 14.4, 5.2, 5.6), with: .color(ink.pale))
            context.dome(158, base: 14.6, width: 6, height: 3.6, ink.leaf)
            context.fill(.box(157.4, 6, 1.2, 5.6), with: .color(ink.accent))
            context.fill(.box(155.8, 7.6, 4.4, 1.2), with: .color(ink.accent))
            context.westernEuropeShape(ink.stone, [(100, 119), (112, 99), (204, 99), (216, 119)])
            for step in 0..<5 {
                let drop = Double(step) * 4
                context.fill(.box(110.6 - drop * 0.6, 100.6 + drop, 94.8 + drop * 1.2, 1.4), with: .color(ink.pale))
            }
        }

        static let street: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(ink.slope, [(24, 132), (36, 118), (220, 118), (220, 132)])
            context.fill(.box(30, 126.4, 190, 1), with: .color(ink.ridge))
            for left in [54.0, 206.0] {
                context.fill(.box(left, 98, 1.3, 26), with: .color(ink.deep))
                context.disc(CGPoint(x: left + 0.6, y: 97), 2.2, ink.pale)
            }
            context.ground(ink)
        }

        static func tram(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 38 + 92 * travel, y: 128)
            for start in [0.0, 27.0] {
                local.westernEuropePlate(CGRect(x: start, y: -18, width: 26, height: 16), cut: 1.1, ink.leaf)
                local.fill(.box(start, -16.6, 26, 8), with: .color(ink.accent))
                local.windows(
                    CGRect(x: start + 0.6, y: -16, width: 24.8, height: 7), columns: 4, rows: 1, ink.deep)
                for wheel in [6.0, 20.0] { local.disc(CGPoint(x: start + wheel, y: -2), 1.9, ink.deep) }
            }
            local.fill(.box(25, -15, 3, 11), with: .color(ink.deep))
            local.westernEuropeLine(ink.deep, 0.9, [(9, -18), (14, -23), (9, -27), (15, -27)])
            local.fill(.box(51.6, -7.6, 1.6, 2), with: .color(ink.pale))
        }
    }
#endif
