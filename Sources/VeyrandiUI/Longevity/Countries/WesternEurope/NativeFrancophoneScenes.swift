#if os(iOS)
    import SwiftUI

    enum NativeFranceScene {
        static let roofs: NativeCountryDrawing = { context, ink in
            for (left, top, width) in [
                (62.0, 100.0, 24.0), (86.0, 94.0, 26.0), (186.0, 90.0, 22.0), (208.0, 96.0, 14.0),
            ] {
                context.fill(.box(left, top, width, 122 - top), with: .color(ink.pale))
                context.westernEuropeShape(
                    ink.mid,
                    [(left, top), (left + 2, top - 9), (left + width - 2, top - 9), (left + width, top)])
                context.windows(
                    CGRect(x: left + 2, y: top - 8, width: width - 4, height: 7), columns: 3, rows: 1, ink.pale)
                context.windows(
                    CGRect(x: left + 1, y: top + 1, width: width - 2, height: 18), columns: 4, rows: 2, ink.ridge)
                context.fill(.box(left, top + 10, width, 1), with: .color(ink.mid))
                context.fill(.box(left + 4, top - 13, 4, 5), with: .color(ink.roof))
            }
        }

        static let tower: NativeCountryDrawing = { context, ink in
            let light = ink.westernEuropeBrown, dark = ink.westernEuropeTar
            let edge = [
                (32.0, 122.0), (26.0, 109.0), (20.4, 97.0), (15.6, 85.0), (11.8, 74.0), (8.2, 60.0), (5.8, 46.0),
                (3.8, 32.0), (2.4, 20.0), (1.8, 14.0),
            ]
            for (side, color) in [(-1.0, light), (1.0, dark)] {
                var leg = Path()
                leg.addLines(edge.map { CGPoint(x: 154 + side * $0.0, y: $0.1) })
                leg.addLine(to: CGPoint(x: 154, y: 14))
                leg.addLine(to: CGPoint(x: 154, y: 78))
                leg.addLine(to: CGPoint(x: 154 + side * 5, y: 78))
                leg.addLine(to: CGPoint(x: 154 + side * 9, y: 94))
                leg.addLine(to: CGPoint(x: 154, y: 94))
                leg.addLine(to: CGPoint(x: 154, y: 101))
                leg.addQuadCurve(
                    to: CGPoint(x: 154 + side * 19, y: 122), control: CGPoint(x: 154 + side * 16, y: 102))
                leg.closeSubpath()
                context.fill(leg, with: .color(color))
            }
            for (top, half, height) in [(94.0, 22.4, 3.4), (73.0, 13.4, 3.0), (14.0, 3.6, 3.0)] {
                context.fill(.box(154 - half, top, half * 2, height), with: .color(dark))
                context.fill(.box(154 - half, top, half * 2, 1), with: .color(ink.accent))
            }
            context.fill(.box(153.3, 6, 1.4, 9), with: .color(dark))
            lattice(&context, ink)
        }

        private static func lattice(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            let rows = [
                (71.0, 10.2, 60.0, 7.4), (60.0, 7.4, 49.0, 5.6), (49.0, 5.6, 39.0, 4.2), (39.0, 4.2, 30.0, 3.0),
            ]
            for (low, wide, high, narrow) in rows {
                context.westernEuropeLine(ink.stone, 0.7, [(154 - wide, low), (154 + narrow, high)])
                context.westernEuropeLine(ink.stone, 0.7, [(154 + wide, low), (154 - narrow, high)])
            }
            for side in [-1.0, 1.0] {
                for (low, high) in [(120.0, 110.0), (110.0, 100.0)] {
                    let outer = 31 - (122 - low) * 0.47, inner = 19 - (122 - low) * 0.12
                    let edge = 31 - (122 - high) * 0.47, near = 19 - (122 - high) * 0.2
                    context.westernEuropeLine(ink.stone, 0.7, [(154 + side * outer, low), (154 + side * near, high)])
                    context.westernEuropeLine(ink.stone, 0.7, [(154 + side * inner, low), (154 + side * edge, high)])
                }
                context.westernEuropeLine(ink.stone, 0.7, [(154 + side * 18, 92), (154 + side * 6.4, 79)])
                context.westernEuropeLine(ink.stone, 0.7, [(154 + side * 10, 92), (154 + side * 12.4, 79)])
            }
        }

        static let bridge: NativeCountryDrawing = { context, ink in
            for (center, height) in [
                (66.0, 18.0), (78.0, 22.0), (91.0, 19.0), (104.0, 24.0), (201.0, 24.0), (214.0, 20.0),
            ] {
                context.tree(center, base: 122, height: height, ink)
            }
            context.westernEuropeShape(ink.stone, [(18, 132), (34, 118), (220, 118), (220, 132)])
            context.fill(.box(32, 117, 188, 2), with: .color(ink.pale))
            for index in 0..<5 {
                let left = 46 + Double(index) * 35
                context.fill(Path(ellipseIn: CGRect(x: left, y: 121.4, width: 29, height: 20)), with: .color(ink.mid))
                context.fill(.box(left + 8, 126.4, 12, 0.9), with: .color(ink.pale))
            }
            context.ground(ink)
        }

        static func balloon(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 52 + 46 * travel, y: 96 - 58 * travel + sin(travel * 8) * 1.4)
            for side in [-1.0, 1.0] {
                local.westernEuropeLine(ink.deep, 0.8, [(side * 7, 9), (side * 3, 20)])
            }
            let shell: [(Double, Double)] = [
                (0, -14), (10, -11), (14, -2), (11.6, 6), (5, 13), (-5, 13), (-11.6, 6), (-14, -2), (-10, -11),
            ]
            local.westernEuropeCurve(ink.accent, shell)
            var skin = local
            skin.clip(to: .westernEuropeCurve(shell))
            for center in [-9.6, 0.0, 9.6] {
                skin.fill(
                    Path(ellipseIn: CGRect(x: center - 2.6, y: -16, width: 5.2, height: 30)),
                    with: .color(ink.pale))
            }
            skin.fill(.box(-16, -3.4, 32, 6.4), with: .color(ink.roof))
            for index in 0..<5 { skin.disc(CGPoint(x: -11.2 + Double(index) * 5.6, y: -0.2), 1.6, ink.pale) }
            local.westernEuropePlate(CGRect(x: -4, y: 19, width: 8, height: 5), cut: 0.7, ink.deep)
        }
    }

    enum NativeLuxembourgScene {
        static let town: NativeCountryDrawing = { context, ink in
            for (left, top, width) in [(144.0, 64.0, 18.0), (206.0, 58.0, 14.0)] {
                let frame = CGRect(x: left, y: top, width: width, height: 82 - top)
                context.westernEuropeTower(frame, light: ink.pale, shade: ink.stone)
                context.hip(frame, height: 7, ink.ridge)
                context.windows(
                    CGRect(x: left + 1, y: top + 2, width: width - 2, height: 14), columns: 3, rows: 2, ink.ridge)
            }
            context.westernEuropeTower(CGRect(x: 164, y: 54, width: 42, height: 28), light: ink.stone, shade: ink.slope)
            context.westernEuropeShape(ink.ridge, [(161, 55), (166, 45), (204, 45), (209, 55)])
            context.arches(CGRect(x: 166, y: 59, width: 38, height: 14), count: 6, ink.ridge)
            for (center, top) in [(170.0, 18.0), (184.0, 10.0), (200.0, 22.0)] {
                context.westernEuropeTower(
                    CGRect(x: center - 4, y: top + 24, width: 8, height: 32), light: ink.pale, shade: ink.stone)
                context.fill(.box(center - 1, top + 29, 2, 6), with: .color(ink.deep))
                context.westernEuropeShape(ink.ridge, [(center - 5, top + 25), (center, top), (center + 5, top + 25)])
                context.westernEuropeShape(ink.mid, [(center - 5, top + 25), (center, top), (center - 0.6, top + 25)])
            }
            context.tree(66, base: 86, height: 19, ink)
            context.tree(76, base: 86, height: 15, ink)
        }

        static let bridge: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(
                ink.ridge, [(26, 132), (38, 116), (46, 98), (54, 86), (84, 84), (80, 104), (92, 132)])
            context.westernEuropeShape(ink.ridge, [(186, 132), (198, 104), (196, 84), (220, 84), (220, 132)])
            context.westernEuropeShape(
                ink.mid, [(38, 116), (46, 98), (54, 86), (64, 86), (56, 106), (60, 132), (26, 132)])
            var span = Path.polygon([(52, 84), (220, 84), (220, 132), (52, 132)])
            span.addEllipse(in: CGRect(x: 90, y: 92, width: 100, height: 80))
            for (left, top, width, foot) in [
                (84.0, 89.0, 6.0, 109.0), (94.0, 88.6, 6.0, 98.0), (180.0, 88.6, 6.0, 98.0), (190.0, 89.0, 6.0, 109.0),
                (60.0, 90.0, 15.0, 134.0), (203.0, 90.0, 13.0, 134.0),
            ] {
                span.addPath(
                    Path(
                        roundedRect: CGRect(x: left, y: top, width: width, height: foot - top),
                        cornerRadii: RectangleCornerRadii(topLeading: width / 2, topTrailing: width / 2)))
            }
            var depth = context
            depth.translateBy(x: 4, y: 0)
            depth.fill(span, with: .color(ink.slope), style: FillStyle(eoFill: true))
            context.fill(span, with: .color(ink.pale), style: FillStyle(eoFill: true))
            var ring = Path()
            ring.addArc(
                center: CGPoint(x: 0, y: 0), radius: 1, startAngle: .degrees(180), endAngle: .degrees(360),
                clockwise: false)
            let arc = ring.applying(CGAffineTransform(a: 52.4, b: 0, c: 0, d: 42.4, tx: 140, ty: 132))
            context.stroke(arc, with: .color(ink.stone), lineWidth: 3)
            context.fill(.box(48, 81, 172, 3.6), with: .color(ink.stone))
        }

        static let valley: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(
                ink.leaf, [(12, 132), (40, 124), (100, 121), (180, 122), (220, 118), (220, 132)])
            context.westernEuropeShape(ink.mid, [(120, 132), (132, 122), (142, 122), (150, 132)])
            for (center, height) in [
                (58.0, 25.0), (70.0, 33.0), (82.0, 26.0), (98.0, 20.0), (168.0, 19.0), (188.0, 27.0), (201.0, 35.0),
                (214.0, 28.0),
            ] {
                context.tree(center, base: 129, height: height, ink)
            }
            context.ground(ink)
        }

        static func tram(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 54 + 47 * travel, y: 81)
            local.westernEuropePlate(CGRect(x: 0, y: -13, width: 58, height: 11.6), cut: 2.4, ink.accent)
            local.fill(.box(2, -11.4, 54, 5.6), with: .color(ink.deep))
            local.fill(.box(1, -14, 56, 1.6), with: .color(ink.pale))
            for joint in [18.6, 38.4] { local.fill(.box(joint, -13, 1.4, 11.6), with: .color(ink.pale)) }
            for door in [8.0, 27.4, 47.0] { local.fill(.box(door, -11.4, 4.4, 9), with: .color(ink.pale)) }
            for wheel in [6.0, 14.0, 25.0, 33.0, 45.0, 52.0] {
                local.disc(CGPoint(x: wheel, y: -1.4), 1.5, ink.deep)
            }
        }
    }

    enum NativeMonacoScene {
        static let massif: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(
                ink.stone,
                [
                    (54, 122), (72, 100), (88, 88), (100, 70), (116, 56), (132, 36), (144, 28), (160, 30), (176, 20),
                    (196, 24), (220, 14), (220, 122),
                ])
            context.westernEuropeShape(
                ink.slope,
                [
                    (132, 36), (144, 28), (160, 30), (176, 20), (196, 24), (220, 14), (220, 122), (140, 122),
                    (130, 84), (138, 60),
                ])
            for (left, top, width) in [
                (82.0, 100.0, 11.0), (92.0, 90.0, 12.0), (103.0, 97.0, 12.0), (110.0, 80.0, 11.0),
            ] {
                let frame = CGRect(x: left, y: top, width: width, height: 120 - top)
                context.westernEuropeTower(
                    frame, light: ink.roof.mix(with: ink.pale, by: 0.6), shade: ink.roof.mix(with: ink.stone, by: 0.5))
                context.hip(frame, height: 3.6, ink.roof)
                context.windows(
                    CGRect(x: left + 1, y: top + 2, width: width - 2, height: 8), columns: 2, rows: 1, ink.ridge)
            }
        }

        static let museum: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(
                ink.ridge,
                [(96, 126), (104, 110), (114, 102), (120, 88), (134, 80), (212, 78), (220, 82), (220, 126)])
            context.westernEuropeShape(
                ink.mid, [(96, 126), (104, 110), (114, 102), (120, 88), (134, 80), (132, 100), (122, 126)])
            context.westernEuropeTower(CGRect(x: 140, y: 64, width: 68, height: 40), light: ink.stone, shade: ink.slope)
            context.arches(CGRect(x: 142, y: 70, width: 64, height: 30), count: 5, ink.ridge)
            context.westernEuropeTower(CGRect(x: 136, y: 36, width: 76, height: 30), light: ink.pale, shade: ink.stone)
            context.fill(.box(134, 64, 80, 2.6), with: .color(ink.mid))
            context.arches(CGRect(x: 138, y: 43, width: 20, height: 19), count: 2, ink.ridge)
            context.arches(CGRect(x: 190, y: 43, width: 20, height: 19), count: 2, ink.ridge)
            context.fill(.box(134, 34.6, 80, 2.2), with: .color(ink.mid))
            context.westernEuropeTower(CGRect(x: 158, y: 24, width: 32, height: 42), light: ink.pale, shade: ink.stone)
            context.fill(.box(156, 22.6, 36, 2.4), with: .color(ink.mid))
            context.fill(.box(162, 36, 24, 27), with: .color(ink.ridge))
            for index in 0..<4 {
                context.fill(.box(161 + Double(index) * 7.5, 36, 3.6, 27), with: .color(ink.pale))
            }
            context.westernEuropeBoxes(
                ink.accent, [CGRect(x: 164, y: 28, width: 20, height: 3)])
            context.westernEuropeBattlement(CGRect(x: 137, y: 32, width: 20, height: 3), count: 5, ink.stone)
            context.westernEuropeBattlement(CGRect(x: 192, y: 32, width: 19, height: 3), count: 5, ink.stone)
            for (center, base, size) in [(118.0, 92.0, 6.0), (128.0, 84.0, 7.0), (216.0, 82.0, 7.0)] {
                context.fill(.box(center - 0.8, base - 8, 1.6, 10), with: .color(ink.deep))
                context.fill(
                    Path(ellipseIn: CGRect(x: center - size, y: base - 13, width: size * 2, height: 7)),
                    with: .color(ink.leaf))
            }
        }

        static let road: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(ink.mid, [(28, 126), (44, 111), (220, 111), (220, 126)])
            context.westernEuropeWaves(
                ink.pale, [CGPoint(x: 60, y: 114), CGPoint(x: 128, y: 113.6), CGPoint(x: 186, y: 114.4)])
            context.palm(62, base: 119, height: 26, lean: -3, ink)
            context.palm(76, base: 119, height: 20, lean: 3, ink)
            context.westernEuropeShape(ink.stone, [(16, 132), (32, 117.6), (220, 117.6), (220, 132)])
            for index in 0..<24 {
                context.fill(
                    .box(30 + Double(index) * 8, 117, 8, 2.2), with: .color(index % 2 == 0 ? ink.roof : ink.pale))
            }
            context.ground(ink)
        }

        static func car(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 36 + 108 * travel, y: 129)
            local.westernEuropeShape(ink.deep, [(8, -9), (10, -13), (12, -13), (13.6, -9)])
            local.westernEuropeCurve(
                ink.accent,
                [
                    (0, -5), (4, -10), (9, -10.6), (14, -9), (22, -10), (33, -9.4), (37, -6.6), (36, -3.6), (18, -3),
                    (4, -3),
                ])
            local.westernEuropeLine(ink.pale, 1.2, [(15.6, -9.6), (17, -13)])
            local.westernEuropeLine(ink.stone, 1.4, [(32, -5.6), (18, -5.4), (3, -4.4)])
            for index in 0..<4 {
                local.fill(.box(22 + Double(index) * 2.4, -8.6, 1, 2.2), with: .color(ink.deep))
            }
            for wheel in [7.0, 30.0] {
                local.disc(CGPoint(x: wheel, y: -4), 4.4, ink.deep)
                local.disc(CGPoint(x: wheel, y: -4), 2.5, ink.pale)
                local.disc(CGPoint(x: wheel, y: -4), 1.1, ink.deep)
            }
        }
    }
#endif
