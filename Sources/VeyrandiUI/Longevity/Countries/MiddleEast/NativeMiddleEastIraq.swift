#if os(iOS)
    import SwiftUI

    enum NativeIraqScene {
        private static let center = 160.0

        static let walls: NativeCountryDrawing = { context, ink in
            let sand = ink.middleEastSand
            context.middleEastMold([
                (sand.shade, [(52, 138), (82, 113), (120, 109), (180, 109), (234, 107), (244, 138)])
            ])
            context.middleEastBoxes(sand.base, [[92, 94, 132, 24]])
            context.middleEastBoxes(sand.shade, [[92, 94, 132, 2], [92, 100, 132, 1]])
            for left in stride(from: 98.0, to: 222, by: 4.6) {
                context.middleEastBoxes(sand.dark, [[left, 97, 2, 1.8]])
            }
            for left in stride(from: 90.0, to: 220, by: 16) {
                context.middleEastRound([left + 4, 91, 8.6, 27], flare: 0.6, sand)
                context.middleEastBoxes(sand.dark, [[left - 0.6, 93.6, 9.2, 1]])
            }
        }

        static let spiral: NativeCountryDrawing = { context, ink in
            let sand = ink.middleEastSand, step = 14.4
            for turn in 0..<6 {
                let place = Double(turn), half = 28 - 4.3 * place, right = half - (turn == 0 ? 0 : 1.4)
                let low = 113 - step * max(place - 0.5, 0), high = turn == 5 ? 34 : 113 - step * (place + 0.5)
                let lowRight = turn == 0 ? 113 : 113 - step * place,
                    highRight = turn == 5 ? 34 : 113 - step * (place + 1)
                let band = Path { path in
                    path.move(to: CGPoint(x: center - half, y: high))
                    path.addQuadCurve(
                        to: CGPoint(x: center + right, y: highRight),
                        control: CGPoint(x: center, y: (high + highRight) / 2 + 3))
                    path.addLine(to: CGPoint(x: center + right + 0.8, y: lowRight + 2))
                    path.addQuadCurve(
                        to: CGPoint(x: center - half - 0.8, y: low + 2),
                        control: CGPoint(x: center, y: (low + lowRight) / 2 + 6))
                    path.closeSubpath()
                }
                context.middleEastInside(band, sand.base) { inner in
                    shades(inner, sand, half)
                    inner.middleEastLine(
                        sand.light, 1.7,
                        [
                            (center - half - 1, high + 0.4), (center, (high + highRight) / 2 + 1.9),
                            (center + right + 1, highRight + 0.4),
                        ])
                    inner.middleEastLine(
                        sand.dark, 0.9,
                        [
                            (center - half - 1, high + 2.6), (center, (high + highRight) / 2 + 4.1),
                            (center + right + 1, highRight + 2.6),
                        ])
                    courses(
                        inner, sand, [center, (low + lowRight) / 2, half],
                        slope: turn == 0 ? 0 : (lowRight - low) / (half * 2))
                }
            }
            crown(context, ink)
            base(context, ink)
        }

        static let tigris: NativeCountryDrawing = { context, ink in
            let sand = ink.middleEastSand
            context.middleEastMold([
                (sand.shade, [(44, 138), (74, 121), (120, 118.6), (180, 118), (234, 117), (244, 138)]),
                (sand.light, [(62, 134), (86, 121), (124, 119.6), (160, 119.4), (130, 122), (92, 124)]),
            ])
            context.middleEastDatePalm([213, 120], height: 40, lean: 3, ink)
            context.middleEastDatePalm([203, 121], height: 27, lean: -4, ink)
            context.middleEastSea(top: 122.4, from: 10, ink)
            context.middleEastSwell(ink.slope, [[60, 126, 16], [100, 128.4, 18], [142, 126, 18], [182, 128.4, 16]])
            context.middleEastSwell(ink.pale, [[80, 128.6, 10], [122, 125.8, 9], [166, 128.8, 10]], height: 1.1)
            for (place, size) in [(104.0, 0.8), (111.0, 1.0), (196.0, 1.0), (204.0, 1.3), (215.0, 1.2)] {
                reeds(context.middleEastPlaced(place, 130, scale: size), ink)
            }
            context.ground(ink)
        }

        static func mashoof(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 4 + 26 * travel, clay = ink.middleEastClay, green = ink.middleEastGreen
            context.middleEastWake([left + 4, 128], travel: travel, ink)
            var place = context.middleEastPlaced(left, 128 + sin(travel * 12) * 0.4)
            place.rotate(by: .degrees(sin(travel * 12 + 1) * 1))
            for index in 0..<9 {
                let foot = 14 + Double(index) * 1.5, sway = sin(travel * 14 + Double(index) * 0.7) * 1.2
                place.middleEastPaint([
                    (
                        index.isMultiple(of: 2) ? green.shade : green.light,
                        [(foot, -4), (foot + 15 + sway, -17 - Double(index % 3) * 2.4), (foot + 3, -4)]
                    )
                ])
            }
            for index in 0..<4 {
                let tip = 31.6 + Double(index) * 3, rise = -19 + Double(index % 2) * 2.6
                place.middleEastMold([
                    (
                        ink.middleEastSand.base,
                        [
                            (tip - 2, rise + 2.4), (tip + 0.4, rise - 2.6), (tip + 2.8, rise - 3.4),
                            (tip + 0.8, rise + 1.6),
                        ]
                    )
                ])
            }
            place.middleEastPaint([(ink.accent, [(19, -9.4), (30, -10.6), (30.4, -8.8), (18.6, -7.4)])])
            place.middleEastLine(ink.middleEastSand.dark, 1.2, [(4, -7.6), (28, -6.6), (50, -8.6)])
            let hull = Path.middleEastSmooth([
                (-4, -15), (0, -8.6), (9, -5), (26, -4), (42, -5), (51, -8.6), (56, -15.6), (54, -6.4), (46, -0.6),
                (26, 1.2), (6, -0.4), (-1.4, -6),
            ])
            place.middleEastInside(hull, clay.dark) { inner in
                inner.middleEastLine(
                    clay.light, 1.4, [(-4, -14), (0, -7.6), (9, -4), (26, -3), (42, -4), (51, -7.6), (56, -14.6)])
                inner.middleEastMold([
                    (ink.deep, [(-4, -4), (10, -1.2), (26, -0.4), (44, -1.4), (56, -5), (56, 4), (-4, 4)])
                ])
            }
            place.middleEastSwell(ink.pale, [[42, 0.6, 11]], height: 2)
        }

        private static func shades(_ inner: GraphicsContext, _ sand: NativeMiddleEastTone, _ half: Double) {
            inner.middleEastPaint([
                (
                    sand.light,
                    [
                        (center - 40, 0), (center - half * 0.5, 0), (center - half * 0.56, 130),
                        (center - 40, 130),
                    ]
                ),
                (
                    sand.shade,
                    [
                        (center + half * 0.34, 0), (center + 40, 0), (center + 40, 130),
                        (center + half * 0.4, 130),
                    ]
                ),
                (
                    sand.dark,
                    [
                        (center + half * 0.78, 0), (center + 40, 0), (center + 40, 130),
                        (center + half * 0.82, 130),
                    ]
                ),
            ])
        }

        private static func courses(
            _ inner: GraphicsContext, _ sand: NativeMiddleEastTone, _ frame: SIMD3<Double>, slope: Double
        ) {
            for (index, along) in [-0.72, -0.3, 0.1, 0.5].enumerated() {
                let left = frame.x + frame.z * along,
                    top = frame.y + slope * (left - frame.x) - (index.isMultiple(of: 2) ? 2.4 : 6)
                inner.middleEastBoxes(along > 0.3 ? sand.dark : sand.shade, [[left, top, frame.z * 0.2, 0.9]])
            }
        }

        private static func crown(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let sand = ink.middleEastSand
            context.middleEastRound([center, 23, 11, 12.6], flare: 0.2, sand)
            context.middleEastArches(sand.dark, [center - 4.8, 26, 9.6, 7], count: 4, rise: 1.4)
            context.middleEastBoxes(sand.shade, [[center - 6, 22.4, 12, 1.4]])
            context.middleEastBoxes(sand.light, [[center - 6, 21.6, 12, 1]])
        }

        private static func base(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let sand = ink.middleEastSand
            context.middleEastBoxes(sand.base, [[center - 33, 113, 66, 7]])
            context.middleEastBoxes(sand.light, [[center - 34, 112, 68, 1.6]])
            context.middleEastBoxes(sand.shade, [[center + 12, 113.6, 21, 6.4]])
            context.middleEastArches(sand.shade, [center - 32, 115, 44, 4.6], count: 9, rise: 1.2)
            context.middleEastArches(sand.dark, [center + 13, 115, 20, 4.6], count: 4, rise: 1.2)
        }

        private static func reeds(_ place: GraphicsContext, _ ink: NativeCountryInk) {
            let green = ink.middleEastGreen
            for (lean, height) in [(-6.0, 11.0), (-3.4, 17.0), (0.4, 21.0), (3.6, 15.0), (6.4, 10.0)] {
                place.middleEastPaint([
                    (lean < 0 ? green.shade : green.base, [(lean * 0.2 - 1, 0), (lean, -height), (lean * 0.2 + 1, 0)])
                ])
            }
            for (lean, height) in [(-3.4, 16.0), (0.4, 20.0)] {
                place.middleEastMold([
                    (
                        ink.middleEastClay.shade,
                        [
                            (lean - 0.9, -height + 1), (lean, -height - 3.4), (lean + 1, -height + 1),
                            (lean, -height + 2.4),
                        ]
                    )
                ])
            }
        }
    }
#endif
