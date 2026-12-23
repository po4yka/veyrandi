#if os(iOS)
    import SwiftUI

    enum NativeMiddleEastCheetah {
        static func gallop(_ context: GraphicsContext, _ ink: NativeCountryInk, _ gait: NativeMiddleEastGait) {
            let coat = ink.accent.mix(with: ink.pale, by: 0.4), far = coat.mix(with: ink.deep, by: 0.18)
            let flex = sin((gait.phase + 0.06) * 2 * .pi)
            let hip = SIMD2(6 + 2.6 * flex, -14.6 - 0.8 * flex), chest = SIMD2(27 - 1.6 * flex, -14.2 + 0.6 * flex)
            limb(context, ink, (hip + [1.4, 0], true), gait.foot(0.12), far)
            limb(context, ink, (chest + [1.2, 0.6], false), gait.foot(0.62), far)
            tail(context, ink, hip, coat, flex: flex)
            let arch = 2.4 * flex
            context.middleEastMold([
                (
                    coat,
                    [
                        (hip.x - 5, hip.y + 0.6), (hip.x - 2, hip.y - 4.6), (hip.x + 4, hip.y - 5),
                        (16.6, -19.6 - arch), (chest.x - 3, chest.y - 5.6),
                        (chest.x + 3.4, chest.y - 4.4), (chest.x + 5, chest.y - 0.4), (chest.x + 1, chest.y + 4),
                        (chest.x - 5, chest.y + 4.2),
                        (16.6, -13.4 - arch * 0.7), (hip.x + 5, hip.y + 2.4), (hip.x - 2, hip.y + 4.4),
                    ]
                ),
                (
                    ink.pale,
                    [
                        (chest.x + 3.8, chest.y + 1), (chest.x + 0.6, chest.y + 4), (chest.x - 5, chest.y + 4.2),
                        (16.6, -13.4 - arch * 0.7),
                        (hip.x + 6, hip.y + 2.2), (16.6, -14.8 - arch * 0.7), (chest.x - 4, chest.y + 2),
                    ]
                ),
            ])
            limb(context, ink, (hip, true), gait.foot(0), coat)
            limb(context, ink, (chest, false), gait.foot(0.5), coat)
            spots(context, ink, [hip.x, hip.y, chest.x, chest.y], arch: arch)
            head(context, ink, chest + [5, -6.4], coat)
        }

        private static func limb(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ joint: (SIMD2<Double>, Bool), _ step: SIMD2<Double>,
            _ color: Color
        ) {
            let (hip, hind) = joint
            let shape = NativeMiddleEastLimb(
                hip: hip, upper: hind ? 8.2 : 8, lower: hind ? 9 : 8.6,
                width: hind ? [6.4, 2.6, 1.8] : [4.6, 2.4, 1.8], hind: hind)
            context.middleEastLimb(shape, step, color, hoof: ink.ridge)
        }

        private static func tail(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ hip: SIMD2<Double>, _ coat: Color, flex: Double
        ) {
            let points = [
                (hip.x - 3.4, hip.y - 2.4), (hip.x - 9, hip.y - 2.6 - flex), (hip.x - 15, hip.y - 1 - flex * 2.4),
                (hip.x - 21, hip.y - 4 - flex * 2),
            ]
            context.middleEastLine(coat, 2, points)
            for index in 0..<2 {
                let start = points[index + 1], end = points[index + 2]
                context.middleEastLine(
                    ink.deep, 2,
                    [
                        (start.0 + (end.0 - start.0) * 0.5, start.1 + (end.1 - start.1) * 0.5),
                        (start.0 + (end.0 - start.0) * 0.76, start.1 + (end.1 - start.1) * 0.76),
                    ])
            }
            context.disc(CGPoint(x: points[3].0, y: points[3].1), 1.2, ink.pale)
        }

        private static func spots(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ body: SIMD4<Double>, arch: Double
        ) {
            var marks = Path()
            for step in 0..<9 {
                let part = Double(step) / 8, level = body.y + (body.w - body.y) * part - arch * sin(part * .pi) * 0.9
                for row in 0..<2 {
                    let left = body.x - 2.6 + (body.z - body.x + 4) * part + Double(row) * 1.2
                    marks.addEllipse(in: CGRect(x: left, y: level - 3.4 + Double(row) * 2.8, width: 1.1, height: 1))
                }
            }
            context.fill(marks, with: .color(ink.deep))
        }

        private static func head(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ spot: SIMD2<Double>, _ coat: Color
        ) {
            let place = context.middleEastPlaced(spot.x, spot.y)
            place.middleEastMold([
                (
                    coat,
                    [
                        (-5, 1.4), (-2.4, -2.4), (1, -4.8), (5, -5), (7.6, -3), (9, -0.6), (7.4, 1), (3.6, 1.2),
                        (0.6, 4.6), (-4, 6),
                    ]
                ),
                (ink.pale, [(5.4, -1.4), (8.4, -1.6), (9, -0.4), (7.2, 0.9), (3.6, 1.1)]),
                (ink.deep, [(0.2, -4.4), (1, -6.4), (3, -6), (3, -4.6)]),
            ])
            place.middleEastLine(ink.deep, 0.7, [(5.8, -2.6), (6.2, -1), (6, 0.8)])
            place.disc(CGPoint(x: 5.4, y: -2.9), 0.65, ink.deep)
            place.disc(CGPoint(x: 8.8, y: -1), 0.6, ink.deep)
        }
    }
#endif
