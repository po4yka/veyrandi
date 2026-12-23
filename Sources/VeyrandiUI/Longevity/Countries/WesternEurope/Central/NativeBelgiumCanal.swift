#if os(iOS)
    import SwiftUI

    extension NativeBelgiumScene {
        static let houses: NativeCountryDrawing = { context, ink in
            gabled(context, ink, CGRect(x: 98, y: 92, width: 22, height: 26), wall: ink.pale)
            gabled(context, ink, CGRect(x: 158, y: 74, width: 22, height: 44), wall: ink.westernEuropeBrick)
            gabled(context, ink, CGRect(x: 138, y: 88, width: 21, height: 30), wall: ink.westernEuropeSand)
            gabled(context, ink, CGRect(x: 120, y: 94, width: 18, height: 24), wall: ink.westernEuropeBrick)
            gabled(context, ink, CGRect(x: 180, y: 66, width: 26, height: 52), wall: ink.roof)
            gabled(context, ink, CGRect(x: 206, y: 82, width: 18, height: 36), wall: ink.haze)
            context.westernEuropeShapes([
                (ink.stone, [(76, 122), (82, 113), (220, 113), (220, 122)]),
                (ink.slope, [(76, 122), (78, 118), (220, 118), (220, 122)]),
            ])
            for index in 0..<10 { context.westernEuropeBars(ink.haze, [[86 + Double(index) * 13.6, 114.6, 7, 1.6]]) }
            willow(context, ink)
        }

        static func gabled(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect, wall: Color) {
            let steps = 4, rise = 4.2, inset = frame.width * 0.42 / Double(steps)
            for step in 0..<steps {
                let edge = Double(step) * inset, top = frame.minY - Double(step + 1) * rise
                context.westernEuropeBars(wall, [[frame.minX + edge, top, frame.width - edge * 2, rise + 0.4]])
                context.westernEuropeBars(
                    ink.pale,
                    [[frame.minX + edge, top - 0.6, inset, 1.2], [frame.maxX - edge - inset, top - 0.6, inset, 1.2]])
            }
            let peak = frame.minY - Double(steps) * rise
            context.westernEuropeBars(wall, [[frame.midX - 1.8, peak - 3, 3.6, 3.4]])
            context.westernEuropeBars(ink.pale, [[frame.midX - 2.4, peak - 3.6, 4.8, 1.2]])
            context.westernEuropeBars(wall, [[frame.minX, frame.minY, frame.width, frame.height]])
            context.westernEuropeBars(
                wall.mix(with: ink.deep, by: 0.18), [[frame.maxX - 2.4, frame.minY - rise, 2.4, frame.height + rise]])
            context.westernEuropeArches(ink.pale, [[frame.midX - 2.8, frame.minY - 10, 5.6, 8]])
            context.westernEuropeArches(ink.deep, [[frame.midX - 1.9, frame.minY - 9, 3.8, 7]])
            let count = frame.width > 20 ? 3 : 2, step = (frame.width - 3) / Double(count)
            for row in stride(from: frame.minY + 3, to: 104, by: 10.4) {
                for index in 0..<count {
                    let left = frame.minX + step * (Double(index) + 0.5) - 1.6
                    context.westernEuropeBars(ink.pale, [[left, row, 4.4, 7.6]])
                    context.westernEuropeBars(
                        ink.deep, [[left + 0.7, row + 0.8, 3, 2.2], [left + 0.7, row + 3.8, 3, 3]])
                }
            }
        }

        static func willow(_ base: GraphicsContext, _ ink: NativeCountryInk) {
            var context = base
            context.translateBy(x: 7, y: 0)
            context.westernEuropeLine(ink.westernEuropeTar, 2.4, [(84, 119), (86, 104), (91, 94)])
            context.westernEuropeLine(ink.westernEuropeTar, 1.6, [(86, 104), (80, 95)])
            context.westernEuropeDiscs(ink.westernEuropeForest, [[92, 86, 9], [82, 84, 9], [98, 93, 6]])
            context.westernEuropeDiscs(ink.leaf, [[84, 80, 8.4], [76, 90, 6.4], [90, 90, 6]])
            let fronds = [(71.0, 14.0), (75.4, 20.0), (80.0, 16.0), (90.4, 17.0), (95.4, 21.0), (100.4, 13.0)]
            for (left, length) in fronds {
                context.fill(
                    Capsule().path(in: CGRect(x: left, y: 90, width: 3, height: length)),
                    with: .color(left < 82 ? ink.leaf : ink.westernEuropeForest))
            }
        }

        static let canal: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(ink.mid, [(14, 132), (28, 119.6), (220, 119.6), (220, 132)])
            context.westernEuropeWaves(
                ink.slope,
                [
                    CGPoint(x: 134, y: 122.6), CGPoint(x: 166, y: 125), CGPoint(x: 196, y: 122),
                    CGPoint(x: 150, y: 127.4),
                ], width: 16)
            context.westernEuropeWaves(ink.pale, [CGPoint(x: 38, y: 122.4), CGPoint(x: 112, y: 126)], width: 12)
            context.ground(ink)
        }

        static func swan(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 9 + 27 * travel, y: 126.6 + sin(travel * 15) * 0.5)
            let nod = sin(travel * 9) * 0.9
            local.westernEuropeShape(ink.haze, [(-9, 0.4), (4, -1.2), (24, -1.2), (34, 0.4), (24, 1.4), (4, 1.4)])
            local.westernEuropeCurve(ink.stone, [(-4, -9), (2, -8), (6, -3), (4, 0), (0, -2)])
            local.westernEuropeCurve(
                ink.pale, [(1, -5), (7, -11.4), (15, -11), (22, -9.6), (27, -6), (25, -1.4), (17, 0.4), (7, 0.2)])
            local.westernEuropeCurve(
                ink.haze, [(-3.4, -10), (4, -13.6), (13, -13), (19, -8), (14, -4.4), (6, -4), (1, -7)])
            local.westernEuropeCurve(ink.stone, [(0, -8), (7, -8.4), (15, -6.4), (12, -4.4), (5, -4.4)])
            var neck = Path()
            neck.move(to: CGPoint(x: 23, y: -5))
            neck.addCurve(
                to: CGPoint(x: 27 + nod, y: -24), control1: CGPoint(x: 33, y: -11),
                control2: CGPoint(x: 19 + nod, y: -17))
            local.stroke(neck, with: .color(ink.pale), style: StrokeStyle(lineWidth: 3.4, lineCap: .round))
            local.westernEuropeCurve(
                ink.pale,
                [(25 + nod, -25), (28 + nod, -27.4), (32 + nod, -25.6), (32.4 + nod, -23.4), (28 + nod, -22.4)])
            local.westernEuropeShapes([
                (ink.accent, [(31.4 + nod, -25.2), (37 + nod, -21.8), (31.6 + nod, -22.4)]),
                (ink.deep, [(29.6 + nod, -25.6), (32.4 + nod, -25.4), (32 + nod, -23)]),
            ])
            local.disc(CGPoint(x: 31.6 + nod, y: -26), 1, ink.deep)
        }
    }
#endif
