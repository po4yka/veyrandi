#if os(iOS)
    import SwiftUI

    extension NativeLuxembourgScene {
        static func vault(from left: Double, to right: Double, base: Double, crown: Double) -> Path {
            Path { path in
                path.move(to: CGPoint(x: left, y: base))
                path.addQuadCurve(
                    to: CGPoint(x: right, y: base), control: CGPoint(x: (left + right) / 2, y: crown * 2 - base))
            }
        }

        static let bridge: NativeCountryDrawing = { context, ink in
            let main = vault(from: 102, to: 182, base: 124, crown: 93)
            context.stroke(vault(from: 107, to: 187, base: 125, crown: 95.6), with: .color(ink.slope), lineWidth: 4)
            var holes = [main]
            for frame in [CGRect(x: 72, y: 93, width: 20, height: 32), CGRect(x: 192, y: 93, width: 20, height: 32)] {
                holes.append(.westernEuropeArch(frame))
            }
            for (index, foot) in [115.0, 107.0, 100.4, 95.4].enumerated() {
                let left = 97.4 + Double(index) * 6.8
                for start in [left, 284 - left - 4.8] {
                    holes.append(.westernEuropeArch(CGRect(x: start, y: 88, width: 4.8, height: foot - 88)))
                }
            }
            context.westernEuropePierced(ink.haze, .box(52, 84, 168, 41), holes: holes)
            context.stroke(main, with: .color(ink.pale), lineWidth: 1.6)
            context.stroke(vault(from: 102, to: 182, base: 122, crown: 91.6), with: .color(ink.stone), lineWidth: 0.9)
            for left in [66.0, 93.2, 188.0, 213.4] {
                context.westernEuropeBars(ink.stone, [[left, 86, 3.6, 39]])
                context.westernEuropeBars(ink.pale, [[left - 0.8, 104, 5.2, 1.4]])
            }
            context.westernEuropeBars(ink.pale, [[48, 81.4, 172, 4]])
            context.westernEuropeBars(ink.slope, [[52, 85.4, 168, 1.2]])
            for index in 0..<21 { context.westernEuropeBars(ink.stone, [[51 + Double(index) * 8.2, 82.4, 4.6, 1.6]]) }
        }

        static let valley: NativeCountryDrawing = { context, ink in
            context.westernEuropeShapes([
                (
                    ink.westernEuropeForest,
                    [
                        (30, 132), (42, 114), (52, 104), (60, 100), (68, 102), (78, 111), (96, 118), (130, 121),
                        (170, 120),
                        (196, 115), (220, 106), (220, 132),
                    ]
                ),
                (ink.leaf, [(20, 132), (36, 124), (70, 118), (110, 123), (160, 124), (220, 119), (220, 132)]),
                (
                    ink.westernEuropeSand,
                    [(84, 132), (104, 127.6), (150, 126.4), (190, 122.6), (194, 123.8), (152, 128.6), (112, 132)]
                ),
            ])
            for (left, base, height) in [
                (48.0, 119.0, 22.0), (60.0, 121.0, 27.0), (84.0, 124.0, 20.0), (190.0, 122.0, 21.0),
                (214.0, 124.0, 28.0),
            ] {
                context.westernEuropeTree(CGPoint(x: left, y: base), height: height, ink)
            }
            for (left, base, height) in [
                (72.0, 126.0, 26.0), (96.0, 126.0, 19.0), (178.0, 124.0, 20.0), (202.0, 126.0, 27.0),
            ] {
                context.westernEuropeSpruce(CGPoint(x: left, y: base), height: height, ink)
            }
            context.westernEuropeBush(CGPoint(x: 126, y: 129), width: 13, bloom: nil, ink)
            context.westernEuropeBush(CGPoint(x: 164, y: 129), width: 10, bloom: nil, ink)
            context.ground(ink)
        }

        static func tram(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 49 + 42 * travel * (2 - travel), y: 81.6)
            local.westernEuropeBars(ink.deep, [[4, -2, 50, 1.6], [16, -13.8, 9, 1.4], [35, -13.8, 9, 1.4]])
            for (left, right) in [(0.0, 18.4), (20.0, 38.0), (39.6, 58.0)] {
                local.westernEuropeBars(
                    ink.haze,
                    [[left + (left == 0 ? 3 : 0), -12.6, right - left - (left == 0 || right == 58 ? 3 : 0), 11]])
            }
            local.westernEuropeShapes([
                (ink.haze, [(4, -12.6), (1.6, -9), (0, -4.6), (0.6, -1.6), (6, -1.6), (6, -12.6)]),
                (ink.haze, [(54, -12.6), (56.4, -9), (58, -4.6), (57.4, -1.6), (52, -1.6), (52, -12.6)]),
                (ink.deep, [(4.4, -11.4), (2.2, -7.8), (1.6, -5.4), (56.4, -5.4), (55.8, -7.8), (53.6, -11.4)]),
            ])
            local.westernEuropeBars(ink.ridge, [[18.4, -12.6, 1.6, 11], [38, -12.6, 1.6, 11]])
            for (left, color) in [(9.0, ink.accent), (24.0, ink.roof), (31.0, ink.leaf), (45.0, ink.accent)] {
                local.westernEuropeBars(color, [[left, -11.4, 4.4, 9.4]])
                local.westernEuropeBars(ink.haze, [[left + 0.7, -10.6, 1.2, 5], [left + 2.5, -10.6, 1.2, 5]])
            }
            local.westernEuropeBars(ink.pale, [[0.4, -4.6, 57.4, 1]])
            for wheel in [6.0, 14.6, 26.0, 33.0, 43.6, 52.0] { local.disc(CGPoint(x: wheel, y: -1.4), 1.4, ink.deep) }
        }
    }
#endif
