#if os(iOS)
    import SwiftUI

    extension NativeSpainScene {
        static let plaza: NativeCountryDrawing = { context, ink in
            house(context, ink, CGRect(x: 82, y: 98, width: 21, height: 31), wall: ink.pale)
            house(context, ink, CGRect(x: 60, y: 105, width: 22, height: 24), wall: ink.westernEuropeSand)
            context.westernEuropeBars(ink.stone, [[90, 84, 5, 9]])
            context.westernEuropeShape(ink.westernEuropeBrown, [(87.6, 81.4), (97.4, 81.4), (95.6, 85), (89.4, 85)])
            nesting(context, ink)
            context.westernEuropeBush(CGPoint(x: 54, y: 129.4), width: 13, bloom: nil, ink)
            for left in [112.8, 153.6, 194.4] {
                context.westernEuropeBars(ink.deep, [[left, 112, 1.2, 17], [left - 1, 127.4, 3.2, 2]])
                context.disc(CGPoint(x: left + 0.6, y: 110.6), 2, ink.accent)
            }
            context.ground(ink)
        }

        static func house(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect, wall: Color) {
            context.westernEuropeTower(frame, light: wall, shade: wall.mix(with: ink.mid, by: 0.35))
            context.westernEuropeShapes([
                (
                    ink.roof,
                    [
                        (frame.minX - 2, frame.minY + 1), (frame.minX + 4, frame.minY - 6),
                        (frame.maxX - 4, frame.minY - 6), (frame.maxX + 2, frame.minY + 1),
                    ]
                ),
                (
                    ink.westernEuropeBrick,
                    [
                        (frame.maxX - 8, frame.minY - 6), (frame.maxX - 4, frame.minY - 6),
                        (frame.maxX + 2, frame.minY + 1), (frame.maxX - 8, frame.minY + 1),
                    ]
                ),
            ])
            for left in [frame.minX + 3, frame.minX + 9, frame.minX + 15] {
                context.westernEuropeBars(ink.deep, [[left, frame.minY + 4.6, 3, 5]])
                context.westernEuropeBars(ink.westernEuropeBrown, [[left - 0.8, frame.minY + 9.6, 4.6, 1.2]])
            }
            context.westernEuropeArches(
                ink.deep, [[frame.minX + 3, frame.maxY - 10, 5, 10], [frame.minX + 12, frame.maxY - 10, 5, 10]])
        }

        static func nesting(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeLine(ink.roof, 0.8, [(92, 82), (92, 77)])
            context.westernEuropeCurve(ink.pale, [(88.6, 75.6), (92, 73.6), (95, 74.6), (94.6, 77), (91, 78)])
            context.westernEuropeCurve(ink.deep, [(86.6, 77.4), (89.6, 75), (92.4, 76), (90, 78)])
            context.westernEuropeLine(ink.pale, 1.4, [(94.4, 75), (95.6, 71), (96, 69)])
            context.westernEuropeLine(ink.roof, 0.9, [(96.6, 69), (100.4, 70.2)])
        }

        static func storks(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var near = context
            near.translateBy(x: 27 + 40 * travel, y: 62 - 20 * travel + sin(travel * 8) * 2)
            stork(near, ink, flap: cos((travel - 1) * 5 * .pi))
            var far = context
            far.translateBy(x: 15 + 45 * travel, y: 92 - 13 * travel + sin(travel * 7) * 1.6)
            far.scaleBy(x: 0.5, y: 0.5)
            stork(far, ink, flap: cos((travel - 1) * 5 * .pi + 0.9))
        }

        static func stork(_ local: GraphicsContext, _ ink: NativeCountryInk, flap: Double) {
            let lift = 0.7 + 0.3 * flap
            wing(local, ink, tip: -23 * lift, shade: true)
            local.westernEuropeLine(ink.roof, 1.2, [(-9, 1.6), (-24, 4.4)])
            local.westernEuropeCurve(ink.pale, [(-13, 1), (-6, -2.4), (3, -3), (9, -1.4), (6, 2.4), (-2, 4), (-9, 3)])
            local.westernEuropeShape(ink.deep, [(-9, 0), (-15.6, 0.2), (-14, 2.6), (-8, 2.6)])
            local.westernEuropeLine(ink.pale, 2.6, [(6, -0.6), (13, -2.4), (17, -4)])
            local.disc(CGPoint(x: 18, y: -4.4), 2, ink.pale)
            local.westernEuropeShape(ink.roof, [(19.2, -5.6), (27.4, -3.2), (19, -3.2)])
            local.disc(CGPoint(x: 18.6, y: -4.8), 0.6, ink.deep)
            wing(local, ink, tip: 19 * lift - 2, shade: false)
        }

        static func wing(_ local: GraphicsContext, _ ink: NativeCountryInk, tip: Double, shade: Bool) {
            local.westernEuropeShape(
                shade ? ink.ridge : ink.deep,
                [
                    (5, 0), (7, tip * 0.5), (4, tip * 0.86), (1, tip), (-0.6, tip * 0.92), (-2.4, tip * 0.98),
                    (-3.4, tip * 0.86),
                    (-5.4, tip * 0.88), (-5.6, tip * 0.72), (-7.4, tip * 0.7), (-7, tip * 0.4), (-6, 0),
                ])
            local.westernEuropeShape(
                shade ? ink.stone : ink.pale,
                [(5, 0), (7, tip * 0.5), (5, tip * 0.7), (0, tip * 0.42), (-5, tip * 0.18), (-5, 0)])
        }
    }
#endif
