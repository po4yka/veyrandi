#if os(iOS)
    import SwiftUI

    extension NativeLiechtensteinScene {
        static func gable(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect) {
            context.westernEuropeTower(frame, light: ink.pale, shade: ink.haze)
            let inset = frame.width / 8
            for step in 0..<3 {
                let edge = Double(step) * inset * 1.2, top = frame.minY - Double(step + 1) * 4
                context.westernEuropeBars(ink.pale, [[frame.minX + edge, top, frame.width - edge * 2, 4.4]])
                context.westernEuropeBars(ink.stone, [[frame.maxX - edge - inset * 1.2, top, inset * 1.2, 1]])
                context.westernEuropeBars(ink.stone, [[frame.minX + edge, top, inset * 1.2, 1]])
            }
            for top in [frame.minY + 1, frame.minY + 8.6] {
                shutter(context, ink, left: frame.midX - 5, top: top)
                shutter(context, ink, left: frame.midX + 2, top: top)
            }
            context.westernEuropeBars(ink.deep, [[frame.midX - 1.2, frame.minY - 7, 2.4, 3.6]])
        }

        static func walls(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let dark = ink.stone.mix(with: ink.mid, by: 0.45)
            context.westernEuropeTower(CGRect(x: 112, y: 84, width: 108, height: 12), light: ink.haze, shade: ink.stone)
            context.westernEuropeBattlement(CGRect(x: 126, y: 81.6, width: 94, height: 2.8), count: 16, ink.haze)
            context.westernEuropeTower(CGRect(x: 104, y: 78, width: 20, height: 24), light: ink.haze, shade: dark)
            context.westernEuropeShapes([
                (ink.roof, [(101.6, 78.6), (114, 68), (114, 78.6)]),
                (ink.westernEuropeBrick, [(114, 68), (126.4, 78.6), (114, 78.6)]),
            ])
            context.westernEuropeBars(ink.deep, [[108, 84, 3.4, 2], [117, 84, 3, 2], [112, 92, 3.4, 2]])
            for left in [134.0, 146.0, 158.0, 170.0, 182.0, 206.0] {
                context.westernEuropeBars(ink.deep, [[left, 88, 1.4, 4]])
            }
        }

        static let vineyard: NativeCountryDrawing = { context, ink in
            for (left, height) in [(134.0, 20.0), (142.0, 25.0), (151.0, 19.0), (160.0, 23.0)] {
                context.westernEuropeSpruce(CGPoint(x: left, y: 116), height: height, ink)
            }
            redHouse(context, ink)
            context.westernEuropeShapes([
                (ink.westernEuropeMeadow, [(30, 132), (54, 118), (90, 112), (220, 112), (220, 132)]),
                (ink.stone, [(8, 132), (16, 124.6), (220, 124.6), (220, 132)]),
                (ink.haze, [(16, 124.6), (18, 123), (220, 123), (220, 124.6)]),
            ])
            for row in 0..<3 {
                let top = 113.4 + Double(row) * 3.3
                for index in 0..<(row == 0 ? 11 : 12) {
                    let left = 80 - Double(row) * 8.4 + Double(index) * 7.2
                    context.westernEuropeBars(ink.westernEuropeTar, [[left + 3.5, top, 1, 3.6]])
                    context.fill(
                        Capsule().path(in: CGRect(x: left, y: top - 1, width: 8, height: 2.6)),
                        with: .color(ink.westernEuropeForest))
                }
            }
            context.westernEuropeBars(
                ink.pale,
                [
                    [40, 127.4, 8, 0.9], [62, 127.4, 8, 0.9], [118, 127.4, 8, 0.9], [140, 127.4, 8, 0.9],
                    [162, 127.4, 8, 0.9], [184, 127.4, 8, 0.9],
                ])
            context.ground(ink)
        }

        static func redHouse(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let wall = ink.roof, dark = ink.westernEuropeBrick
            context.westernEuropeShape(ink.westernEuropeTar, [(184, 100), (188, 90), (220, 90), (220, 100)])
            context.westernEuropeBars(dark, [[186, 99, 34, 24]])
            context.westernEuropeBars(wall, [[170, 98, 22, 25]])
            for step in 0..<4 {
                let edge = Double(step) * 2.7
                context.westernEuropeBars(wall, [[170 + edge, 94 - Double(step) * 4, 22 - edge * 2, 4.4]])
                context.westernEuropeBars(
                    ink.pale,
                    [[170 + edge, 93.6 - Double(step) * 4, 2.7, 1], [189.3 - edge, 93.6 - Double(step) * 4, 2.7, 1]])
            }
            for (left, top) in [
                (174.0, 97.4), (183.4, 97.4), (174.0, 105.4), (183.4, 105.4), (178.8, 88.4), (197.0, 103.0),
                (206.0, 103.0), (214.0, 103.0),
            ] {
                context.westernEuropeBars(ink.pale, [[left - 0.8, top - 0.8, 5.4, 5.8]])
                context.westernEuropeBars(ink.deep, [[left, top, 1.6, 4.4], [left + 2.2, top, 1.6, 4.4]])
            }
        }

        static func bus(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            let distance = 44 * travel * (2 - travel)
            local.translateBy(x: 14 + distance, y: 128.6 + sin(travel * 32) * 0.25)
            let paint = ink.accent, dark = paint.mix(with: ink.deep, by: 0.25)
            local.westernEuropeCurve(
                paint,
                [(0, -4), (-0.4, -14), (1.6, -19), (12, -20), (29, -19.6), (32, -17), (33, -10), (33, -3.4), (4, -3)])
            local.westernEuropeShapes([
                (paint, [(31, -11.4), (42.6, -10.4), (44, -8.6), (44, -3.6), (31, -3.6)]),
                (dark, [(0, -5.4), (44, -5.4), (44, -3.4), (0, -3.4)]),
                (ink.haze, [(3, -20.2), (28, -20.2), (31, -18), (0.4, -18)]),
                (ink.haze, [(43.4, -10.6), (45, -10.2), (45, -4.6), (43.4, -4.6)]),
                (ink.deep, [(28.6, -16.8), (30.8, -16.8), (32, -11.4), (28.6, -11.4)]),
            ])
            for index in 0..<4 { local.westernEuropeBars(ink.deep, [[2 + Double(index) * 6.6, -16.8, 5, 5.6]]) }
            local.westernEuropeBars(ink.pale, [[0, -9.4, 33, 1]])
            local.westernEuropeBars(ink.westernEuropeBrown, [[6, -21.8, 5.6, 1.8], [13, -21.4, 7, 1.4]])
            for wheel in [8.4, 37.4] {
                local.westernEuropeCurve(
                    ink.deep,
                    [(wheel - 5.6, -3), (wheel - 3.6, -7), (wheel, -8.2), (wheel + 3.6, -7), (wheel + 5.6, -3)])
                local.westernEuropeWheel(
                    CGPoint(x: wheel, y: -3.4), radius: 3.4, turn: distance / 3.4, tyre: ink.westernEuropeTar,
                    spoke: ink.haze)
            }
            local.disc(CGPoint(x: 43, y: -10.4), 1.3, ink.pale)
        }
    }
#endif
