#if os(iOS)
    import SwiftUI

    enum NativeUnitedKingdomScene {
        static let palace: NativeCountryDrawing = { context, ink in
            context.cloud(78, 34, width: 26, ink)
            context.westernEuropeShape(
                ink.stone, [(60, 112), (60, 98), (70, 98), (70, 90), (84, 90), (84, 95), (98, 95), (98, 112)])
            context.fill(.box(142, 78, 78, 34), with: .color(ink.slope))
            context.westernEuropeShape(ink.slope, [(168, 78), (171, 62), (175, 48), (179, 62), (182, 78)])
            for index in 0..<8 {
                let left = 146 + Double(index) * 7.6
                context.westernEuropeShape(ink.slope, [(left - 1.4, 79), (left + 0.6, 70), (left + 2.6, 79)])
                context.fill(.box(left, 80, 1.2, 32), with: .color(ink.mid))
                for (top, height) in [(83.0, 8.0), (95.0, 9.0)] {
                    context.fill(.box(left + 2.8, top, 3.2, height), with: .color(ink.ridge))
                }
            }
            context.westernEuropeTower(CGRect(x: 196, y: 44, width: 22, height: 68), light: ink.stone, shade: ink.slope)
            for left in [194.5, 215.5] {
                context.fill(.box(left, 40, 4, 72), with: .color(ink.stone))
                context.westernEuropeShape(ink.ridge, [(left - 0.6, 40), (left + 2, 31), (left + 4.6, 40)])
            }
            context.arches(CGRect(x: 199, y: 50, width: 16, height: 24), count: 2, ink.ridge)
            context.arches(CGRect(x: 199, y: 80, width: 16, height: 18), count: 2, ink.ridge)
        }

        static let tower: NativeCountryDrawing = { context, ink in
            context.westernEuropeTower(CGRect(x: 121, y: 54, width: 22, height: 58), light: ink.pale, shade: ink.stone)
            for index in 0..<5 {
                context.fill(.box(123.4 + Double(index) * 4, 58, 1, 52), with: .color(ink.mid))
            }
            for top in [68.0, 82.0, 96.0] { context.fill(.box(121, top, 22, 1.2), with: .color(ink.mid)) }
            context.westernEuropeTower(CGRect(x: 119, y: 33, width: 26, height: 22), light: ink.pale, shade: ink.stone)
            for top in [32.0, 54.0] { context.fill(.box(118, top, 28, 1.8), with: .color(ink.mid)) }
            context.disc(CGPoint(x: 132, y: 44), 8.6, ink.ridge)
            context.disc(CGPoint(x: 132, y: 44), 7, ink.pale)
            context.westernEuropeLine(ink.deep, 1.1, [(132, 38.6), (132, 44), (135.4, 45.8)])
            context.westernEuropeTower(CGRect(x: 120.5, y: 26, width: 23, height: 6), light: ink.pale, shade: ink.stone)
            context.arches(CGRect(x: 121.5, y: 27, width: 21, height: 5), count: 6, ink.deep)
            context.westernEuropeShape(ink.ridge, [(118.6, 26), (125, 18), (139, 18), (145.4, 26)])
            context.westernEuropeShape(ink.mid, [(118.6, 26), (125, 18), (131, 18), (129, 26)])
            context.fill(.box(126.4, 14.6, 11.2, 3.4), with: .color(ink.accent))
            context.westernEuropeShape(ink.ridge, [(125.4, 14.8), (132, 6), (138.6, 14.8)])
            context.westernEuropeShape(ink.mid, [(125.4, 14.8), (132, 6), (131, 14.8)])
            for (center, height) in [(104.0, 24.0), (114.0, 19.0), (152.0, 18.0)] {
                context.tree(center, base: 112, height: height, ink)
            }
        }

        static let bridge: NativeCountryDrawing = { context, ink in
            let iron = ink.leaf.mix(with: ink.deep, by: 0.4)
            context.westernEuropeShape(iron, [(22, 132), (38, 108), (220, 108), (220, 132)])
            for index in 0..<4 {
                let left = 47 + Double(index) * 45
                context.fill(
                    Path(ellipseIn: CGRect(x: left, y: 113, width: 39, height: 40)), with: .color(ink.mid))
                context.westernEuropeWaves(
                    ink.pale, [CGPoint(x: left + 9, y: 122), CGPoint(x: left + 19, y: 125.6)], width: 10)
                context.fill(.box(left - 5, 107, 4, 25), with: .color(ink.leaf))
            }
            context.fill(.box(36, 106.6, 184, 2), with: .color(ink.westernEuropeMeadow))
            for left in [60.0, 88.0, 194.0] {
                context.fill(.box(left - 0.5, 95, 1.2, 12), with: .color(ink.deep))
                for side in [-3.0, 0.0, 3.0] {
                    context.disc(CGPoint(x: left + side, y: side == 0 ? 93 : 96), 1.5, ink.accent)
                }
            }
            context.ground(ink)
        }

        static func bus(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 40 + 124 * travel, y: 107)
            let red = ink.roof.mix(with: ink.accent, by: 0.3)
            local.westernEuropePlate(CGRect(x: 0, y: -23, width: 34, height: 21), cut: 1.7, red)
            local.windows(CGRect(x: 1.4, y: -21.6, width: 31, height: 6.4), columns: 5, rows: 1, ink.deep)
            local.windows(CGRect(x: 6, y: -12.4, width: 21, height: 6.4), columns: 3, rows: 1, ink.deep)
            local.fill(.box(1.4, -12, 4, 10), with: .color(ink.deep))
            local.fill(.box(28.6, -11.4, 5.4, 4.4), with: .color(ink.pale))
            local.fill(.box(0, -14.2, 34, 1.5), with: .color(ink.pale))
            for wheel in [9.0, 27.0] {
                local.disc(CGPoint(x: wheel, y: -2.6), 2.9, ink.deep)
                local.disc(CGPoint(x: wheel, y: -2.6), 1.1, ink.pale)
            }
        }
    }

    enum NativeIrelandScene {
        static let headlands: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 96, y: 50), radius: 14, ink)
            context.westernEuropeShape(
                ink.stone, [(64, 122), (67, 104), (66, 96), (70, 86), (86, 83), (106, 79), (122, 76), (122, 122)])
            context.westernEuropeShape(
                ink.westernEuropeMeadow,
                [(70, 86), (86, 83), (106, 79), (122, 76), (122, 80), (104, 84), (86, 87), (69, 89)])
            context.westernEuropeShape(
                ink.slope,
                [(94, 122), (99, 104), (98, 90), (104, 70), (122, 66), (142, 60), (160, 58), (160, 122)])
            context.westernEuropeShape(
                ink.mid, [(112, 122), (114, 100), (111, 86), (115, 69), (122, 68), (120, 90), (124, 122)])
            for (left, top, width) in [
                (101.0, 80.0, 9.0), (118.0, 84.0, 20.0), (100.0, 96.0, 10.0), (124.0, 102.0, 16.0),
                (102.0, 110.0, 8.0),
            ] {
                context.fill(.box(left, top, width, 1.2), with: .color(ink.stone))
            }
            context.westernEuropeShape(
                ink.leaf.mix(with: ink.pale, by: 0.12),
                [(104, 70), (122, 66), (142, 60), (160, 58), (160, 64), (140, 66), (121, 71), (103, 74)])
        }

        static let cliff: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(
                ink.ridge,
                [
                    (128, 126), (134, 112), (132, 96), (137, 82), (136, 70), (142, 56), (162, 52), (190, 49), (220, 42),
                    (220, 126),
                ])
            context.westernEuropeShape(
                ink.mid,
                [
                    (128, 126), (134, 112), (132, 96), (137, 82), (136, 70), (141, 60), (150, 62), (147, 80), (151, 98),
                    (146, 114), (150, 126),
                ])
            context.westernEuropeShape(
                ink.mid, [(172, 126), (176, 104), (171, 84), (175, 62), (188, 60), (185, 84), (191, 106), (187, 126)])
            for (left, top, width) in [
                (138.0, 74.0, 32.0), (152.0, 84.0, 17.0), (134.5, 94.0, 34.0), (152.0, 105.0, 20.0),
                (190.0, 72.0, 30.0),
                (178.0, 90.0, 30.0), (194.0, 100.0, 26.0), (160.0, 116.0, 24.0),
            ] {
                context.fill(.box(left, top, width, 1.3), with: .color(ink.slope))
            }
            context.westernEuropeShape(
                ink.leaf,
                [
                    (142, 56), (162, 52), (190, 49), (220, 42), (220, 54), (204, 55), (194, 59), (178, 57), (162, 60),
                    (150, 60), (140, 63),
                ])
            let tower = CGRect(x: 172, y: 28, width: 15, height: 24)
            context.westernEuropeTower(tower, light: ink.pale, shade: ink.stone)
            context.westernEuropeBattlement(CGRect(x: 171, y: 25, width: 17, height: 3.4), count: 4, ink.pale)
            context.westernEuropeTower(CGRect(x: 187, y: 24, width: 6, height: 28), light: ink.stone, shade: ink.slope)
            context.westernEuropeBattlement(CGRect(x: 186.4, y: 21.6, width: 7.2, height: 2.6), count: 3, ink.stone)
            context.fill(.box(177, 34, 2.4, 6), with: .color(ink.deep))
            context.fill(.box(176.4, 45, 3.6, 6), with: .color(ink.deep))
        }

        static let sea: NativeCountryDrawing = { context, ink in
            context.water(top: 115, from: 24, ink)
            for (left, width) in [(107.0, 20.0), (132.0, 26.0), (170.0, 30.0), (208.0, 12.0)] {
                context.fill(
                    Capsule().path(in: CGRect(x: left, y: 116, width: width, height: 2.4)), with: .color(ink.pale))
            }
            context.ground(ink)
        }

        static func hooker(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 40 + 58 * travel, y: 127 + sin(travel * 14) * 0.8)
            let sail = ink.roof, shade = ink.roof.mix(with: ink.deep, by: 0.25)
            local.westernEuropeLine(ink.deep, 1.1, [(17, -6), (17, -37)])
            local.westernEuropeLine(ink.deep, 1, [(28, -7), (40, -10)])
            local.westernEuropeShape(sail, [(16, -9), (1, -10), (5, -30), (16, -35)])
            local.westernEuropeShape(shade, [(18.4, -35), (28, -11), (18.4, -10)])
            local.westernEuropeShape(sail, [(21, -33), (39, -11), (30, -12)])
            local.westernEuropeShape(
                ink.deep, [(-1, -9), (4, -7.6), (24, -7), (31, -9.6), (29, -3), (25, 0), (5, 0), (1, -3)])
            local.fill(.box(3, -5.6, 25, 1), with: .color(ink.pale))
        }
    }

    enum NativeIsleOfManScene {
        static let hills: NativeCountryDrawing = { context, ink in
            context.fill(.hill(74...300, peak: CGPoint(x: 190, y: 66)), with: .color(ink.slope))
            context.fill(.hill(24...190, peak: CGPoint(x: 96, y: 34)), with: .color(ink.mid))
            for (center, base, height) in [(74.0, 108.0, 15.0), (84.0, 104.0, 18.0), (94.0, 102.0, 14.0)] {
                context.tree(center, base: base, height: height, ink)
            }
        }

        static let wheel: NativeCountryDrawing = { context, ink in
            let center = CGPoint(x: 156, y: 66), dark = ink.roof.mix(with: ink.deep, by: 0.45)
            context.westernEuropeTower(CGRect(x: 198, y: 92, width: 22, height: 38), light: ink.pale, shade: ink.stone)
            context.arches(CGRect(x: 199, y: 98, width: 21, height: 32), count: 2, ink.ridge)
            for step in 0..<48 {
                let angle = Double(step) * .pi / 24
                context.westernEuropeLine(
                    dark, 1.4,
                    [
                        (center.x + cos(angle) * 44, center.y + sin(angle) * 44),
                        (center.x + cos(angle) * 48, center.y + sin(angle) * 48),
                    ])
            }
            for step in 0..<20 {
                let angle = Double(step) * .pi / 10
                context.westernEuropeLine(
                    ink.ridge, 0.9, [(center.x, center.y), (center.x + cos(angle) * 42, center.y + sin(angle) * 42)])
            }
            for (radius, width) in [(43.0, 4.4), (36.0, 1.4)] {
                context.stroke(
                    Path(
                        ellipseIn: CGRect(
                            x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)),
                    with: .color(ink.roof), lineWidth: width)
            }
            context.disc(center, 5, ink.deep)
            context.disc(center, 2.4, ink.accent)
            tower(&context, ink)
            context.westernEuropeShape(ink.pale, [(124, 130), (128, 98), (188, 98), (192, 130)])
            context.westernEuropeShape(ink.stone, [(164, 98), (188, 98), (192, 130), (166, 130)])
            context.fill(.box(126, 96, 64, 3), with: .color(ink.stone))
            context.arches(CGRect(x: 130, y: 105, width: 56, height: 25), count: 3, ink.ridge)
        }

        private static func tower(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeShape(ink.pale, [(100, 130), (102, 24), (113, 24), (115, 130)])
            context.westernEuropeShape(ink.stone, [(109, 24), (113, 24), (115, 130), (110, 130)])
            for index in 0..<6 {
                let top = 34 + Double(index) * 15
                context.westernEuropeLine(ink.mid, 1.4, [(101.6, top + 7), (113.8, top)])
            }
            context.fill(.box(99, 22, 46, 2.2), with: .color(ink.ridge))
            context.fill(.box(99, 16.4, 46, 1), with: .color(ink.roof))
            for index in 0..<12 {
                context.fill(.box(99 + Double(index) * 4.1, 16.4, 0.9, 6), with: .color(ink.roof))
            }
        }

        static let glen: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(ink.leaf, [(36, 132), (56, 126), (110, 124), (220, 124), (220, 132)])
            for (center, height) in [(212.0, 24.0), (200.0, 17.0)] {
                context.tree(center, base: 130, height: height, ink)
            }
            context.ground(ink)
        }

        static func train(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 40 + 98 * travel, y: 129)
            let drift = sin(travel * 22)
            for (place, radius) in [(29.0, 2.4), (22.0, 3.4), (12.0, 4.4)] {
                local.disc(CGPoint(x: place + drift, y: -22 - radius * 2.2), radius, ink.haze)
            }
            local.fill(.box(0, -14, 17, 11), with: .color(ink.roof))
            local.windows(CGRect(x: 0.6, y: -13, width: 16, height: 6), columns: 3, rows: 1, ink.pale)
            local.fill(.box(-1, -15.4, 19, 1.8), with: .color(ink.deep))
            local.fill(.box(17, -5, 4, 1.2), with: .color(ink.deep))
            local.fill(.box(21, -16, 7, 13), with: .color(ink.accent))
            local.fill(.box(22.6, -13.6, 3.8, 4.4), with: .color(ink.pale))
            local.fill(.box(20, -17.6, 9, 1.8), with: .color(ink.deep))
            local.westernEuropePlate(CGRect(x: 26, y: -11.6, width: 14, height: 8), cut: 1.4, ink.accent)
            local.fill(.box(35, -18, 2.8, 7), with: .color(ink.deep))
            local.disc(CGPoint(x: 31, y: -11.6), 1.8, ink.deep)
            for wheel in [4.0, 13.0, 25.0, 31.0, 37.0] { local.disc(CGPoint(x: wheel, y: -2.2), 2.2, ink.deep) }
        }
    }
#endif
