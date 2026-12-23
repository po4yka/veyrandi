#if os(iOS)
    import SwiftUI

    enum NativeKuwaitScene {
        static let coast: NativeCountryDrawing = { context, ink in
            let sand = ink.middleEastSand
            context.middleEastMold([
                (sand.shade, [(16, 150), (52, 117.6), (92, 111), (140, 112), (190, 111), (236, 109), (244, 150)])
            ])
            for (left, top, width) in [
                (62.0, 105.0, 13.0), (74.0, 99.0, 11.0), (84.0, 103.0, 15.0), (98.0, 106.0, 12.0), (206.0, 100.0, 16.0),
            ] {
                context.middleEastBoxes(sand.base, [[left, top, width, 117 - top]])
                context.middleEastBoxes(sand.shade, [[left + width * 0.66, top, width * 0.34, 117 - top]])
                context.middleEastBoxes(sand.light, [[left - 0.6, top - 1, width + 1.2, 1.4]])
                context.middleEastArches(sand.dark, [left + 1, top + 4, width * 0.62, 5], count: 2, rise: 1.6)
                context.middleEastBoxes(ink.middleEastClay.dark, [[left - 1, top + 2, width * 0.5, 0.8]])
            }
            context.middleEastDatePalm([58, 117], height: 22, lean: -2, ink)
        }

        static let boum: NativeCountryDrawing = { context, ink in
            sail(context, ink, tack: [84, 76], peak: [167, 12], clew: [174, 90])
            sail(context, ink, tack: [166, 80], peak: [213, 38], clew: [210, 92])
            rigging(context, ink)
            hull(context, ink)
        }

        static let sea: NativeCountryDrawing = { context, ink in
            context.middleEastSea(top: 119, from: 20, ink)
            context.middleEastSwell(
                ink.pale, [[92, 120.4, 22], [112, 121.4, 40], [150, 121, 44], [188, 120.4, 22]], height: 2.2)
            context.middleEastSwell(
                ink.slope, [[60, 123, 18], [90, 127, 20], [132, 126, 20], [176, 127.4, 20], [198, 124, 14]])
            context.middleEastSwell(ink.pale, [[70, 126, 10], [114, 128.6, 10], [158, 128.8, 11]], height: 1.1)
            context.ground(ink)
        }

        static func gulls(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, start) in [SIMD2(34.0, 88.0), SIMD2(8.0, 100.0), SIMD2(6.0, 74.0)].enumerated() {
                let lag = travel + [0, 0.0667, -0.016][index]
                var place = context.middleEastPlaced(
                    start.x + 6 + 42 * NativeMiddleEastWing.glide(travel), start.y - 44 * travel + sin(lag * 8) * 1.6,
                    scale: 0.74 - Double(index) * 0.1
                )
                place.rotate(by: .degrees(-12 + 8 * travel))
                NativeMiddleEastFlyers.gull(place, ink, NativeMiddleEastWing.beat(lag, count: 7.5))
            }
        }

        private static func sail(
            _ context: GraphicsContext, _ ink: NativeCountryInk, tack: SIMD2<Double>, peak: SIMD2<Double>,
            clew: SIMD2<Double>
        ) {
            let run = peak - tack,
                cloth = Path { path in
                    path.move(to: CGPoint(x: tack.x, y: tack.y))
                    path.addLine(to: CGPoint(x: peak.x, y: peak.y))
                    path.addQuadCurve(
                        to: CGPoint(x: clew.x, y: clew.y),
                        control: CGPoint(x: clew.x + run.x * 0.12, y: (peak.y + clew.y) * 0.5))
                    path.addQuadCurve(
                        to: CGPoint(x: tack.x, y: tack.y), control: CGPoint(x: tack.x + run.x * 0.56, y: clew.y + 3))
                    path.closeSubpath()
                }
            context.middleEastInside(cloth, ink.pale) { inner in
                inner.middleEastMold([
                    (
                        ink.stone,
                        [
                            (peak.x - run.x * 0.2, peak.y), (peak.x - run.x * 0.1, peak.y + 30),
                            (clew.x - run.x * 0.2, clew.y + 6), (clew.x + 30, clew.y + 6), (peak.x + 30, peak.y),
                        ]
                    )
                ])
                for part in [0.22, 0.4, 0.58, 0.76] {
                    let start = tack + run * part
                    inner.middleEastLine(
                        ink.haze, 0.8,
                        [
                            (start.x, start.y), (start.x + run.x * 0.07, (start.y + clew.y) / 2),
                            (start.x + run.x * 0.05, clew.y + 6),
                        ])
                }
            }
            let reach = run * 0.05
            context.middleEastLine(
                ink.middleEastClay.dark, 1.9,
                [(tack.x - reach.x, tack.y - reach.y), (peak.x + reach.x, peak.y + reach.y)])
            for part in stride(from: 0.1, to: 1, by: 0.16) {
                let knot = tack + run * part
                context.disc(CGPoint(x: knot.x, y: knot.y), 1.15, ink.accent)
            }
        }

        private static func rigging(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            for (foot, top) in [(SIMD2(132.0, 100.0), SIMD2(124.0, 30.0)), (SIMD2(190.0, 98.0), SIMD2(186.0, 46.0))] {
                context.fill(.middleEastTaper(foot, top, 1.5, 0.9), with: .color(ink.middleEastClay.dark))
                context.disc(CGPoint(x: top.x, y: top.y), 1.4, ink.accent)
            }
            for (start, end) in [
                ((124.0, 32.0), (82.0, 86.0)), ((124.4, 34.0), (152.0, 102.0)), ((186.2, 48.0), (204.0, 96.0)),
            ] {
                context.middleEastLine(ink.ridge, 0.7, [start, end])
            }
        }

        private static func hull(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let wood = ink.middleEastClay
            context.middleEastPaint([
                (wood.dark, [(76, 77), (79, 76), (86, 92), (100, 121), (97, 121), (83, 94)]),
                (wood.dark, [(213, 82), (216, 83), (211, 100), (206, 121), (203, 121)]),
            ])
            let shell = Path { path in
                path.move(to: CGPoint(x: 80, y: 84))
                path.addCurve(
                    to: CGPoint(x: 214, y: 90), control1: CGPoint(x: 112, y: 106), control2: CGPoint(x: 176, y: 108))
                path.addQuadCurve(to: CGPoint(x: 205, y: 124), control: CGPoint(x: 208, y: 106))
                path.addLine(to: CGPoint(x: 99, y: 124))
                path.addQuadCurve(to: CGPoint(x: 80, y: 84), control: CGPoint(x: 91, y: 106))
            }
            context.middleEastInside(shell, wood.shade) { inner in
                for (index, drop) in [1.2, 5.4, 9.4, 13.2, 17].enumerated() {
                    let curve = [
                        (78.0, 84 + drop), (106.0, 96.4 + drop), (148.0, 101.6 + drop), (186.0, 98.6 + drop),
                        (216.0, 90 + drop),
                    ]
                    inner.middleEastLine(
                        index == 0 ? ink.accent : (index == 1 ? ink.pale : wood.dark), index == 0 ? 2.6 : 0.9, curve)
                }
                inner.middleEastMold([(wood.dark, [(178, 90), (188, 100), (186, 126), (222, 126), (222, 84)])])
                inner.middleEastMold([
                    (ink.pale, [(86, 118), (120, 119), (170, 119.6), (214, 116), (214, 130), (86, 130)])
                ])
                for left in stride(from: 192.0, to: 210, by: 5.4) {
                    inner.middleEastBoxes(ink.accent, [[left, 101.4 - (left - 192) * 0.2, 2.8, 3.4]])
                }
            }
            for left in [184.0, 192, 200, 208] {
                context.middleEastBoxes(wood.dark, [[left, 89 - (left - 184) * 0.1, 1.1, 10]])
            }
            context.middleEastLine(wood.base, 1.4, [(182, 89), (196, 87.8), (211, 85.6)])
            context.middleEastLine(wood.base, 0.9, [(183, 93), (196, 92), (211, 89.4)])
        }
    }
#endif
