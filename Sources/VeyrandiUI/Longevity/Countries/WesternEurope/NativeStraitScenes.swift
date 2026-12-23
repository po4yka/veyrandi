#if os(iOS)
    import SwiftUI

    enum NativeGuernseyScene {
        static let sea: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 112, y: 52), radius: 13, ink)
            context.westernEuropeShape(ink.pale, [(76, 98), (77.4, 72), (81.6, 72), (83, 98)])
            context.westernEuropeShape(ink.stone, [(80, 72), (81.6, 72), (83, 98), (80, 98)])
            context.fill(.box(76.4, 70.6, 6.2, 1.6), with: .color(ink.deep))
            context.fill(.box(77.6, 66, 3.8, 4.6), with: .color(ink.accent))
            context.dome(79.5, base: 66, width: 5, height: 3.4, ink.deep)
            context.westernEuropeShape(ink.ridge, [(66, 104), (71, 97), (78, 94), (86, 95), (92, 104)])
            context.water(top: 101, from: 22, ink)
        }

        static let fort: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(ink.pale, [(147, 80), (150, 38), (178, 38), (181, 80)])
            context.westernEuropeShape(ink.stone, [(168, 38), (178, 38), (181, 80), (169, 80)])
            context.fill(.box(148, 34, 32, 4.6), with: .color(ink.pale))
            context.fill(.box(168, 34, 12, 4.6), with: .color(ink.stone))
            context.fill(.box(149, 38.4, 30, 1.4), with: .color(ink.mid))
            for (left, top) in [(155.0, 48.0), (171.0, 48.0), (163.0, 60.0)] {
                context.fill(.box(left, top, 2.8, 5.6), with: .color(ink.deep))
            }
            var ring = Path()
            ring.move(to: CGPoint(x: 110, y: 108))
            ring.addLine(to: CGPoint(x: 115, y: 78))
            ring.addQuadCurve(to: CGPoint(x: 213, y: 78), control: CGPoint(x: 164, y: 68))
            ring.addLine(to: CGPoint(x: 219, y: 108))
            ring.closeSubpath()
            context.fill(ring, with: .color(ink.slope))
            var shade = context
            shade.clip(to: ring)
            shade.fill(.box(184, 60, 40, 50), with: .color(ink.mid))
            for (left, top, width) in [
                (118.0, 86.0, 12.0), (138.0, 82.0, 14.0), (160.0, 88.0, 13.0), (124.0, 95.0, 14.0), (150.0, 97.0, 16.0),
                (192.0, 84.0, 12.0), (198.0, 94.0, 13.0),
            ] {
                shade.fill(.box(left, top, width, 1.2), with: .color(ink.stone))
            }
            for (left, top) in [(124.0, 80.0), (142.0, 77.6), (161.0, 76.8), (180.0, 77.6), (198.0, 80.0)] {
                context.fill(.box(left, top, 5.4, 4), with: .color(ink.deep))
            }
            context.westernEuropeShape(
                ink.ridge,
                [
                    (88, 122), (96, 111), (106, 108), (114, 101), (126, 106), (142, 103), (160, 107), (180, 102),
                    (198, 106), (212, 100), (220, 104), (220, 122),
                ])
            context.westernEuropeShape(ink.mid, [(160, 107), (180, 102), (184, 110), (170, 114)])
        }

        static let meadow: NativeCountryDrawing = { context, ink in
            var field = Path()
            field.move(to: CGPoint(x: 14, y: 132))
            field.addQuadCurve(to: CGPoint(x: 116, y: 118), control: CGPoint(x: 60, y: 119))
            field.addQuadCurve(to: CGPoint(x: 220, y: 110), control: CGPoint(x: 180, y: 118))
            field.addLine(to: CGPoint(x: 220, y: 132))
            context.fill(field, with: .color(ink.leaf))
            for (center, base, size) in [
                (196.0, 117.0, 5.0), (206.0, 115.0, 7.0), (214.0, 117.0, 5.0), (166.0, 122.0, 4.0),
            ] {
                context.disc(CGPoint(x: center, y: base), size, ink.leaf.mix(with: ink.deep, by: 0.35))
                for (side, drop) in [(-0.5, -0.2), (0.1, -0.6), (0.5, 0.1)] {
                    context.disc(CGPoint(x: center + side * size, y: base + drop * size), 1, ink.accent)
                }
            }
            context.ground(ink)
        }

        static func cow(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 36 + 72 * travel, y: 129)
            let coat = ink.accent.mix(with: ink.pale, by: 0.15), shade = ink.westernEuropeBrown
            let swing = sin(travel * 12 * .pi) * 0.7
            local.westernEuropeLegs(shade, [7, 27], from: -10, width: 2.8, swing: -swing)
            local.westernEuropeLine(shade, 1.1, [(1.6, -19), (-0.6, -14), (0, -8)])
            local.westernEuropeCurve(
                coat,
                [(1.6, -19), (10, -21), (20, -20), (28, -21.6), (31, -16), (28, -9), (18, -7.4), (8, -8), (2, -11)])
            local.westernEuropeCurve(ink.pale, [(10, -21), (17, -20.4), (18, -14), (13, -10), (9, -14)])
            local.westernEuropeCurve(ink.pale, [(24, -10), (29, -13), (30, -9), (25, -7.4)])
            local.westernEuropeLegs(coat, [5, 9.6, 25, 29], from: -10, width: 2.8, swing: swing)
            local.westernEuropeCurve(
                coat, [(26, -20), (32, -25), (37, -25), (43, -18.6), (42, -16), (37, -17), (32, -13), (28, -13)])
            local.westernEuropeCurve(ink.pale, [(40, -20), (43.4, -18.4), (42.4, -15.8), (39.4, -16.6)])
            local.westernEuropeShape(shade, [(33, -24.4), (28.8, -26), (30, -22.6)])
            local.disc(CGPoint(x: 37, y: -21.6), 0.8, ink.deep)
        }
    }

    enum NativeJerseyScene {
        static let sunset: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 104, y: 84), radius: 24, ink)
            context.cloud(60, 38, width: 24, ink)
            context.water(top: 100, from: 20, ink)
            for (left, top, width) in [(90.0, 104.0, 28.0), (94.0, 109.0, 20.0), (98.0, 114.0, 12.0)] {
                context.fill(.box(left, top, width, 1.6), with: .color(ink.haze))
            }
        }

        static let lighthouse: NativeCountryDrawing = { context, ink in
            let light = ink.roof.mix(with: ink.stone, by: 0.5), dark = ink.roof.mix(with: ink.deep, by: 0.5)
            context.westernEuropeShape(ink.pale, [(155, 84), (158, 38), (172, 38), (175, 84)])
            context.westernEuropeShape(ink.stone, [(167, 38), (172, 38), (175, 84), (168, 84)])
            context.fill(.box(154.6, 35.6, 20.8, 2.6), with: .color(ink.deep))
            context.fill(.box(155.4, 31.6, 19.2, 1), with: .color(ink.deep))
            for index in 0..<6 {
                context.fill(.box(155.4 + Double(index) * 3.64, 31.6, 0.9, 4.4), with: .color(ink.deep))
            }
            context.fill(.box(160, 24, 10, 11.6), with: .color(ink.accent))
            for left in [160.0, 164.5, 169.0] { context.fill(.box(left, 24, 1, 11.6), with: .color(ink.deep)) }
            context.dome(165, base: 24, width: 13, height: 7, ink.roof)
            context.fill(.box(164.5, 13, 1, 5), with: .color(ink.deep))
            for top in [46.0, 60.0] { context.fill(.box(163, top, 2.6, 5), with: .color(ink.deep)) }
            context.westernEuropeTower(CGRect(x: 178, y: 72, width: 24, height: 16), light: ink.pale, shade: ink.stone)
            context.gable(CGRect(x: 178, y: 72, width: 24, height: 16), height: 7, ink.ridge)
            context.windows(CGRect(x: 179, y: 74, width: 21, height: 10), columns: 3, rows: 1, ink.deep)
            context.westernEuropeShape(
                light,
                [
                    (86, 132), (96, 117), (106, 115), (112, 102), (124, 98), (130, 88), (142, 86), (148, 80), (180, 82),
                    (200, 85), (208, 97), (220, 101), (220, 132),
                ])
            for shape: [(Double, Double)] in [
                [(112, 102), (124, 98), (120, 112), (128, 132), (108, 132), (112, 116)],
                [(142, 86), (148, 80), (160, 82), (152, 98), (158, 114), (150, 132), (138, 132), (144, 108)],
                [(180, 82), (200, 85), (208, 97), (220, 101), (220, 132), (182, 132), (190, 112), (180, 98)],
            ] {
                context.westernEuropeShape(dark, shape)
            }
        }

        static let causeway: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(
                ink.stone, [(150, 132), (158, 126), (186, 123), (220, 112), (220, 118), (192, 128), (182, 132)])
            context.westernEuropeShape(
                ink.ridge,
                [(74, 132), (80, 124), (90, 125), (100, 119), (112, 123), (124, 121), (140, 126), (152, 132)])
            context.westernEuropeShape(
                ink.ridge, [(188, 132), (198, 126), (206, 127), (213, 120), (220, 121), (220, 132)])
            context.westernEuropeWaves(
                ink.pale, [CGPoint(x: 44, y: 114), CGPoint(x: 62, y: 107), CGPoint(x: 52, y: 123)], width: 15)
            context.ground(ink)
        }

        static func yacht(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 32 + 42 * travel, y: 118 + sin(travel * 13) * 0.8)
            local.rotate(by: .degrees(-3 + 3 * sin(travel * 11)))
            local.westernEuropeLine(ink.deep, 1.1, [(14, -5), (14, -40)])
            local.westernEuropeShape(ink.pale, [(13, -39), (13, -8), (0, -8), (5, -22)])
            local.westernEuropeShape(ink.stone, [(13, -20), (13, -8), (0, -8), (2.6, -15)])
            local.westernEuropeCurve(ink.accent, [(15.4, -39), (26, -30), (32, -18), (28, -9), (18, -10), (18, -24)])
            local.westernEuropeCurve(ink.pale, [(24, -31.6), (29, -25), (30.6, -19), (19, -20), (19.4, -27)])
            local.westernEuropeShape(ink.roof, [(-1, -6), (30, -6), (25, 0), (3, 0)])
            local.fill(.box(-0.6, -6.6, 31, 1.4), with: .color(ink.pale))
        }
    }

    enum NativeGibraltarScene {
        static let rock: NativeCountryDrawing = { context, ink in
            let outline: [(Double, Double)] = [
                (80, 120), (88, 98), (96, 78), (100, 56), (106, 38), (113, 24), (119, 20), (128, 29), (138, 34),
                (147, 25), (154, 23), (163, 33), (172, 46), (184, 60), (194, 78), (206, 90), (220, 94), (220, 120),
            ]
            context.westernEuropeShape(ink.pale, outline)
            context.westernEuropeShape(
                ink.stone,
                [
                    (119, 20), (128, 29), (138, 34), (147, 25), (154, 23), (163, 33), (172, 46), (184, 60), (194, 78),
                    (206, 90), (220, 94), (220, 120), (124, 120), (118, 96), (124, 74), (116, 52), (121, 36),
                ])
            context.westernEuropeShape(
                ink.slope, [(100, 56), (107, 52), (104, 70), (110, 88), (102, 104), (94, 104), (96, 78)])
            for shape: [(Double, Double)] in [
                [(134, 46), (142, 40), (150, 42), (146, 54), (136, 58)],
                [(154, 34), (160, 38), (166, 52), (158, 56), (152, 46)],
            ] {
                context.westernEuropeShape(ink.slope, shape)
            }
            context.westernEuropeShape(
                ink.leaf,
                [
                    (90, 104), (100, 98), (110, 100), (118, 86), (128, 78), (136, 64), (146, 66), (152, 58), (164, 64),
                    (174, 60), (184, 72), (194, 82), (206, 92), (220, 96), (220, 120), (84, 120),
                ])
            context.westernEuropeShape(
                ink.leaf.mix(with: ink.deep, by: 0.3),
                [(150, 120), (156, 98), (168, 88), (182, 90), (194, 96), (220, 100), (220, 120)])
        }

        static let town: NativeCountryDrawing = { context, ink in
            context.westernEuropeTower(CGRect(x: 126, y: 74, width: 15, height: 18), light: ink.pale, shade: ink.stone)
            context.westernEuropeBattlement(CGRect(x: 125.4, y: 71, width: 16.2, height: 3.4), count: 4, ink.pale)
            context.fill(.box(131, 79, 2.4, 5), with: .color(ink.deep))
            for (left, top, width) in [
                (98.0, 105.0, 15.0), (112.0, 98.0, 14.0), (125.0, 104.0, 18.0), (142.0, 95.0, 14.0),
                (155.0, 102.0, 17.0),
                (171.0, 106.0, 14.0),
            ] {
                let frame = CGRect(x: left, y: top, width: width, height: 118 - top)
                context.westernEuropeTower(frame, light: ink.pale, shade: ink.stone)
                context.hip(frame, height: 4.4, ink.roof)
                context.windows(
                    CGRect(x: left + 1, y: top + 1.6, width: width - 2, height: 9), columns: 3, rows: 1, ink.deep)
            }
            context.westernEuropeShape(ink.stone, [(186, 118), (192, 104), (220, 101), (220, 118)])
            context.westernEuropeShape(ink.pale, [(202, 104), (203.4, 68), (210.6, 68), (212, 104)])
            context.westernEuropeShape(ink.roof, [(202.6, 88), (203, 78), (211, 78), (211.4, 88)])
            context.fill(.box(201.6, 66, 10.8, 2), with: .color(ink.deep))
            context.fill(.box(204, 60, 6, 6), with: .color(ink.accent))
            context.dome(207, base: 60, width: 8, height: 5, ink.deep)
        }

        static let strait: NativeCountryDrawing = { context, ink in
            context.water(top: 114, from: 12, ink)
            context.fill(.box(96, 113, 124, 2.4), with: .color(ink.stone))
            context.ground(ink)
        }

        static func dolphins(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var above = context
            above.clip(to: .box(0, 0, 220, 121))
            for (start, lag) in [(54.0, 0.0), (25.0, 0.26)] {
                let phase = travel * 2.5 + lag, part = phase - phase.rounded(.down)
                var local = above
                local.translateBy(x: start + 30 * travel, y: 134 - 38 * sin(.pi * part))
                local.rotate(by: .radians(-0.95 * cos(.pi * part)))
                local.westernEuropeShape(ink.deep, [(-12, 1), (-19, -4), (-16.6, 1), (-19, 6)])
                local.westernEuropeShape(ink.deep, [(-3, -4), (-6, -10), (3.4, -4.6)])
                local.westernEuropeCurve(
                    ink.ridge,
                    [
                        (-13.4, 1), (-8, -3), (-1, -5.6), (6, -5), (10.4, -2.6), (15.6, -1), (15.2, 1), (9, 2),
                        (2, 3.6),
                        (-6, 3),
                    ])
                local.westernEuropeCurve(ink.pale, [(-7, 2.6), (0, 1.4), (9, 0.4), (14.6, 0.8), (8, 2.4), (1, 3.8)])
                local.westernEuropeShape(ink.deep, [(3, 2), (0, 8), (-1.4, 7), (-1, 2)])
                local.disc(CGPoint(x: 8.6, y: -1.4), 0.8, ink.deep)
            }
        }
    }
#endif
