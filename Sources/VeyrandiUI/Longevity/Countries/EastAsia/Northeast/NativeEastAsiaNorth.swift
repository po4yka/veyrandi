#if os(iOS)
    import SwiftUI

    enum NativeJapanScene {
        static let mountain: NativeCountryDrawing = { context, ink in
            context.fill(cone, with: .color(ink.slope))
            var shade = Path()
            shade.move(to: CGPoint(x: 130, y: 25))
            shade.addLine(to: CGPoint(x: 136, y: 26))
            shade.addQuadCurve(to: CGPoint(x: 238, y: 132), control: CGPoint(x: 164, y: 96))
            for (across, down) in [(146.0, 132.0), (136, 104), (142, 84), (132, 62), (135, 44)] {
                shade.addLine(to: CGPoint(x: across, y: down))
            }
            shade.closeSubpath()
            context.fill(shade, with: .color(ink.mid.mix(with: ink.pale, by: 0.2)))
            context.eastAsiaFill(
                ink.pale,
                .polygon([
                    (112, 26), (118, 24), (124, 27), (130, 24), (136, 26), (142.1, 39.7), (149, 52.6), (143, 50),
                    (139, 61), (133, 51), (128, 65), (122, 52), (116, 62), (110, 51), (105, 58), (99, 52.6),
                    (105.9, 39.7),
                ]))
            context.eastAsiaFill(
                ink.stone.mix(with: ink.pale, by: 0.3),
                .polygon([
                    (130, 24), (136, 26), (142.1, 39.7), (149, 52.6), (143, 50), (139, 61), (134, 52), (136, 42),
                ]))
            context.eastAsiaFill(
                ink.stone.mix(with: ink.pale, by: 0.5), .polygon([(108, 40), (111, 34), (112, 50), (109, 47)]),
                .polygon([(119, 34), (121.6, 32), (122, 48), (119, 44)]))
            for (across, down, length) in [
                (104.0, 66.0, 9.0), (116.0, 70.0, 11.0), (127.0, 73.0, 9.0), (92.0, 78.0, 10.0), (108.0, 88.0, 10.0),
            ] {
                context.eastAsiaLine(ink.haze, [(across, down), (across - 1.6, down + length)], width: 1.1)
            }
        }

        private static var cone: Path {
            Path { path in
                path.move(to: CGPoint(x: 10, y: 132))
                path.addQuadCurve(to: CGPoint(x: 112, y: 26), control: CGPoint(x: 84, y: 96))
                path.addLine(to: CGPoint(x: 118, y: 24))
                path.addLine(to: CGPoint(x: 124, y: 27))
                path.addLine(to: CGPoint(x: 130, y: 24))
                path.addLine(to: CGPoint(x: 136, y: 26))
                path.addQuadCurve(to: CGPoint(x: 238, y: 132), control: CGPoint(x: 164, y: 96))
                path.closeSubpath()
            }
        }

        static let pagoda: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.eastAsiaGrove,
                .eastAsiaLand([(44, 132), (76, 118), (116, 108), (150, 104), (186, 96), (220, 92)]))
            for (center, base, height) in [(158.0, 108.0, 24.0), (213.0, 102.0, 30.0)] {
                context.conifer(center, base: base, height: height, ink)
            }
            let center = 186.0
            var raised = context
            raised.translateBy(x: 0, y: -9)
            raised.eastAsiaFill(ink.stone, .box(center - 21, 106, 42, 12))
            raised.eastAsiaFill(ink.pale, .box(center - 22, 104.6, 44, 2))
            raised.eastAsiaFill(ink.eastAsiaDusk, .box(center + 8, 106.6, 13, 12))
            raised.eastAsiaFill(
                ink.haze, .polygon([(center - 5, 105), (center + 5, 105), (center + 7, 118), (center - 7, 118)]))
            for step in 0..<4 {
                raised.eastAsiaFill(ink.eastAsiaDusk, .box(center - 5.6, 107 + Double(step) * 2.8, 11.2, 0.8))
            }
            for tier in 0..<5 { storey(&raised, ink, center, tier) }
            raised.eastAsiaFill(ink.accent, .box(center - 0.7, 20, 1.4, 28), .box(center - 2.6, 43.6, 5.2, 1.6))
            for ring in 0..<9 {
                let reach = 2.8 - Double(ring) * 0.13
                raised.eastAsiaFill(ink.accent, .box(center - reach, 41 - Double(ring) * 1.8, reach * 2, 0.9))
            }
            raised.eastAsiaFill(
                ink.accent, .polygon([(center, 17.6), (center + 1.7, 20.6), (center, 24), (center - 1.7, 20.6)]))
        }

        private static func storey(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ center: Double, _ tier: Int
        ) {
            let base = 105 - Double(tier) * 12.4, size = Double(4 - tier), half = 9 + size * 1.1
            context.eastAsiaFill(ink.pale, .box(center - half, base - 8, half * 2, 8))
            context.eastAsiaFill(ink.stone, .box(center + half * 0.36, base - 8, half * 0.64, 8))
            context.eastAsiaFill(ink.deep, .box(center - half * 0.22, base - 7, half * 0.44, 7))
            for post in 0..<4 {
                context.eastAsiaFill(
                    ink.roof, .box(center - half + Double(post) * (half * 2 - 1.5) / 3, base - 8, 1.5, 8))
            }
            context.eastAsiaFill(
                ink.roof, .box(center - half - 2.6, base - 3.2, half * 2 + 5.2, 0.9),
                .box(center - half - 2.6, base - 1.3, half * 2 + 5.2, 1.3))
            for rail in 0..<7 {
                context.eastAsiaFill(
                    ink.roof, .box(center - half - 2.4 + Double(rail) * (half * 2 + 4) / 6, base - 3.2, 0.8, 2.6))
            }
            let eave = 17 + size * 1.7
            context.eastAsiaFill(
                ink.roof,
                .polygon([
                    (center - eave * 0.84, base - 8.4), (center + eave * 0.84, base - 8.4), (center + half, base - 6),
                    (center - half, base - 6),
                ]))
            context.eastAsiaFill(
                ink.ridge, .eastAsiaRoof(center, base - 7.4, height: 7, eave: eave, ridge: 7.4 + size * 0.9))
            for side in [-1.0, 1.0] {
                context.eastAsiaLine(
                    ink.mid,
                    [(center + side * (7.4 + size * 0.9), base - 13.6), (center + side * eave * 0.66, base - 10.2)],
                    width: 0.8)
                context.disc(CGPoint(x: center + side * (eave - 0.8), y: base - 7.6), 0.8, ink.accent)
            }
        }

        static let blossom: NativeCountryDrawing = { context, ink in
            let pink = ink.roof.mix(with: ink.pale, by: 0.62), rose = ink.roof.mix(with: ink.pale, by: 0.38)
            for (center, base, width) in [
                (144.0, 118.0, 30.0), (214.0, 118.0, 28.0), (112.0, 120.0, 27.0), (78.0, 121.0, 22.0),
            ] {
                context.eastAsiaLine(
                    ink.deep, [(center + 1, 124), (center - 1, base - width * 0.2), (center + 1, base - width * 0.5)],
                    width: 1.8)
                context.eastAsiaLine(
                    ink.deep, [(center - 0.6, base - width * 0.1), (center + width * 0.24, base - width * 0.4)],
                    width: 1.2)
                context.eastAsiaLine(
                    ink.deep, [(center - 0.4, base - width * 0.16), (center - width * 0.24, base - width * 0.42)],
                    width: 1.2)
                context.eastAsiaBush(center, base: base - width * 0.2, width: width, rose)
                context.eastAsiaBush(center - width * 0.06, base: base - width * 0.34, width: width * 0.7, pink)
                for (shift, lift) in [(-0.3, 0.44), (0.02, 0.6), (0.24, 0.5), (-0.1, 0.36), (0.12, 0.76), (-0.2, 0.7)] {
                    context.disc(CGPoint(x: center + width * shift, y: base - width * lift), 1, ink.pale)
                }
            }
            context.eastAsiaFill(ink.leaf, .eastAsiaLand([(24, 132), (60, 127), (120, 125), (220, 123)]))
            for pier in 0..<7 {
                let left = 46 + Double(pier) * 28
                context.eastAsiaFill(ink.stone, .box(left, 123, 6, 9))
                context.eastAsiaFill(ink.eastAsiaDusk, .box(left + 3.6, 123, 2.4, 9))
            }
            context.eastAsiaFill(ink.ridge, .polygon([(30, 125), (28, 121), (220, 121), (220, 125)]))
            context.eastAsiaFill(ink.stone, .box(27, 120, 193, 1.8))
            context.ground(ink)
        }

        static func express(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let distance = 98 * travel
            var local = context
            local.translateBy(x: 28 + distance, y: 119.6)
            local.eastAsiaFill(ink.deep, .box(2, -1.8, 66, 1.4))
            for (index, wheel) in [6.0, 11.0, 26.0, 31.0, 47.0, 52.0, 66.0].enumerated() {
                local.disc(CGPoint(x: wheel, y: -1.4), 1.6, ink.deep)
                let angle = distance / 1.6 + Double(index)
                local.disc(CGPoint(x: wheel + cos(angle) * 0.8, y: -1.4 + sin(angle) * 0.8), 0.5, ink.stone)
            }
            local.eastAsiaFill(
                ink.pale,
                .eastAsiaSoft([
                    (-2, -13), (30, -12), (56, -12), (66, -11), (74, -6.4), (84, -3.6), (80, -2), (40, -2), (-2, -1.6),
                ]))
            local.eastAsiaFill(ink.stone, .polygon([(0.6, -4), (76, -4), (72, -2.2), (0.6, -2.2)]))
            local.eastAsiaFill(ink.accent, .polygon([(0.4, -5.4), (77, -5.4), (78.6, -4), (0.4, -4)]))
            for window in 0..<12 where window % 4 != 3 {
                local.eastAsiaFill(ink.deep, .box(3 + Double(window) * 4.6, -9.6, 3, 2.8))
            }
            for door in [17.0, 35.4, 53.8] { local.eastAsiaFill(ink.haze, .box(door, -10.4, 2.4, 5)) }
            for joint in [22.0, 43.0] { local.eastAsiaFill(ink.mid, .box(joint, -12, 0.9, 10)) }
            local.eastAsiaFill(ink.deep, .eastAsiaSoft([(60, -10.6), (65, -10.4), (71, -7), (66, -6.6), (60, -7)]))
            local.eastAsiaFill(ink.eastAsiaDusk, .box(9, -13.6, 9, 1.4), .box(38, -13.4, 7, 1.2))
            local.disc(CGPoint(x: 75.4, y: -5), 0.8, ink.pale)
        }
    }
#endif
