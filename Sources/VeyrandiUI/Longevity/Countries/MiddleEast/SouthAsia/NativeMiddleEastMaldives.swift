#if os(iOS)
    import SwiftUI

    enum NativeMaldivesScene {
        static let island: NativeCountryDrawing = { context, ink in
            let sand = ink.middleEastSand
            context.middleEastMold([
                (sand.shade, [(140, 100), (152, 87), (176, 82), (204, 80), (236, 80), (238, 100)]),
                (sand.light, [(146, 98), (156, 88), (180, 84), (206, 82), (190, 88), (168, 92)]),
            ])
            for (spot, width, height) in [
                (SIMD2(178.0, 86.0), 24.0, 13.0), (SIMD2(198.0, 85.0), 28.0, 17.0), (SIMD2(216.0, 85.0), 24.0, 14.0),
            ] {
                context.middleEastClump(spot, width: width, height: height, ink.middleEastGreen)
            }
            context.middleEastCoconutPalm([176, 86], height: 48, lean: -11, ink)
            context.middleEastCoconutPalm([212, 86], height: 60, lean: -6, ink)
            context.middleEastCoconutPalm([194, 86], height: 38, lean: 5, ink)
        }

        static let lagoon: NativeCountryDrawing = { context, ink in
            bungalow(context, ink)
            context.fill(surface, with: .color(ink.mid))
            context.middleEastInside(surface, ink.mid) { inner in
                inner.middleEastMold([
                    (
                        ink.slope,
                        [
                            (20, 96), (46, 90), (100, 88), (170, 88), (240, 86), (240, 99), (190, 101), (120, 97),
                            (60, 98),
                        ]
                    ),
                    (ink.ridge, [(20, 140), (40, 124), (74, 119), (110, 120), (150, 126), (170, 140)]),
                    (ink.slope, [(130, 140), (144, 122), (160, 108), (184, 101), (240, 98), (240, 140)]),
                    (ink.stone, [(168, 140), (180, 124), (200, 115), (240, 112), (240, 140)]),
                ])
            }
            context.middleEastSwell(
                ink.pale, [[66, 94, 12], [96, 92.6, 14], [128, 95, 12], [160, 93, 14], [196, 94.6, 14]], height: 1.4)
        }

        static let reef: NativeCountryDrawing = { context, ink in
            let clay = ink.middleEastClay, green = ink.middleEastGreen
            for (spot, width, height, tone) in [
                (SIMD2(122.0, 130.0), 16.0, 8.0, green), (SIMD2(156.0, 130.0), 20.0, 11.0, clay),
                (SIMD2(188.0, 130.0), 20.0, 10.0, green), (SIMD2(216.0, 130.0), 18.0, 12.0, clay),
            ] { context.middleEastClump(spot, width: width, height: height, tone) }
            coral(context.middleEastPlaced(138, 130, scale: 0.94), ink.accent, ink.middleEastSand.base)
            coral(context.middleEastPlaced(172, 130, scale: 1.15), clay.base, clay.light)
            coral(context.middleEastPlaced(204, 130), ink.accent, ink.middleEastSand.base)
            for (left, width) in [(108.0, 7.0), (146.0, 6.0), (182.0, 6.0)] {
                context.middleEastMold([
                    (
                        ink.stone,
                        [
                            (left, 131), (left - 1, 127), (left + width * 0.5, 125.4), (left + width + 1, 127),
                            (left + width, 131),
                        ]
                    )
                ])
                for step in 0..<3 {
                    context.middleEastLine(
                        ink.slope, 0.8, [(left + 1 + Double(step) * 2, 126.8), (left + 1.4 + Double(step) * 2, 130)])
                }
            }
            for (spot, size, color) in [
                (SIMD2(150.0, 106.0), 1.0, ink.accent), (SIMD2(162.0, 101.6), 0.9, ink.accent),
                (SIMD2(170.0, 108.0), 1.0, ink.accent), (SIMD2(186.0, 105.0), 1.1, ink.roof),
                (SIMD2(200.0, 110.0), 0.9, ink.roof),
            ] { fish(context.middleEastPlaced(spot.x, spot.y, scale: size), ink, color) }
            context.ground(ink)
        }

        static func manta(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var place = context.middleEastPlaced(62 + 32 * travel, 109 - 2 * sin(travel * .pi * 2), scale: 0.72)
            place.rotate(by: .degrees(-5 + 6 * sin(travel * .pi * 2 + 0.6)))
            NativeMiddleEastRay.swim(place, ink, beat: sin((1 - travel) * .pi * 5 + 0.7))
        }

        private static var surface: Path {
            Path { path in
                path.move(to: CGPoint(x: 26, y: 132))
                path.addCurve(
                    to: CGPoint(x: 62, y: 90), control1: CGPoint(x: 34, y: 116), control2: CGPoint(x: 44, y: 96))
                for index in 0..<10 {
                    let left = 62 + Double(index) * 16.4
                    path.addQuadCurve(to: CGPoint(x: left + 16.4, y: 90), control: CGPoint(x: left + 8.2, y: 93))
                }
                path.addLine(to: CGPoint(x: 226, y: 132))
                path.closeSubpath()
            }
        }

        private static func bungalow(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let sand = ink.middleEastSand, wood = ink.middleEastClay
            for left in [105.0, 114, 124, 134, 144, 153] { context.middleEastBoxes(wood.dark, [[left, 80, 1.4, 15]]) }
            context.middleEastBoxes(sand.shade, [[102, 78.6, 64, 1.8]])
            context.middleEastBoxes(wood.shade, [[102, 80.4, 64, 1]])
            context.middleEastBoxes(sand.light, [[109, 66, 16, 12.6]])
            context.middleEastBoxes(sand.shade, [[125, 66, 9, 12.6]])
            context.middleEastBoxes(ink.ridge, [[112, 69, 4.4, 9.6], [118.6, 69, 4.4, 4.6], [127.4, 69, 4, 4.6]])
            for left in stride(from: 138.0, to: 165, by: 5) {
                context.middleEastBoxes(wood.dark, [[left, 74.6, 0.9, 4]])
            }
            context.middleEastBoxes(wood.dark, [[137, 74.4, 28, 0.9]])
            let roof = Path.middleEastSmooth([
                (103, 67), (110, 60), (115, 52), (120, 48.6), (125, 52), (131, 60), (139, 67), (121, 68.4),
            ])
            context.middleEastInside(roof, sand.base) { inner in
                inner.middleEastPaint([(sand.dark, [(121, 46), (124, 58), (127, 70), (142, 70), (142, 46)])])
                for (top, left) in [(56.0, 112.0), (60.6, 108.0), (64.6, 105.0)] {
                    inner.middleEastLine(sand.shade, 0.9, [(left, top), (left + 6, top + 0.6), (124, top)])
                }
            }
            context.middleEastMold([(wood.shade, [(117, 50), (120, 46.6), (123, 50), (120, 51.4)])])
        }

        private static func coral(_ place: GraphicsContext, _ color: Color, _ tip: Color) {
            for (end, width) in [
                (SIMD2(-10.0, -11.0), 2.6), (SIMD2(-4.0, -16.0), 3.0), (SIMD2(3.4, -17.0), 3.0),
                (SIMD2(10.0, -10.4), 2.6),
            ] {
                let bend = SIMD2(end.x * 0.6, end.y * 0.44)
                place.middleEastLine(color, width, [(0, 0), (bend.x, bend.y), (end.x, end.y)])
                place.middleEastLine(
                    color, width * 0.7, [(bend.x, bend.y), (bend.x + (end.x < 0 ? -4 : 4), bend.y - 4.4)])
                place.disc(CGPoint(x: end.x, y: end.y), width * 0.34, tip)
            }
        }

        private static func fish(_ place: GraphicsContext, _ ink: NativeCountryInk, _ color: Color) {
            place.middleEastMold([(color, [(-4, 0), (0, -2.4), (4, -0.6), (4.6, 0), (4, 0.6), (0, 2.4)])])
            place.middleEastPaint([
                (color, [(-3, 0), (-6.4, -2.4), (-5.4, 0), (-6.4, 2.4)]),
                (ink.pale, [(-0.8, -2), (0.8, -2.2), (0.8, 2.2), (-0.8, 2)]),
            ])
            place.disc(CGPoint(x: 2.8, y: -0.5), 0.55, ink.deep)
        }
    }

    enum NativeMiddleEastRay {
        static func swim(_ place: GraphicsContext, _ ink: NativeCountryInk, beat: Double) {
            place.middleEastLine(
                ink.deep, 1.2, [(-12, 0), (-20, 0.6 + beat), (-28, -beat * 1.6), (-35, 1.4 - beat * 2)])
            place.fill(
                wing(side: -1, tip: SIMD2(-3, -19 + beat * 5)), with: .color(ink.deep.mix(with: ink.mid, by: 0.4)))
            place.fill(wing(side: 1, tip: SIMD2(-5, 19 + beat * 5)), with: .color(ink.deep))
            place.middleEastMold([
                (
                    ink.deep,
                    [(-13, 0), (-6, -4), (4, -6.4), (12, -5.6), (15.6, -2), (15.6, 3), (12, 6.4), (4, 6.6), (-6, 4)]
                ),
                (ink.deep, [(12, -6), (16, -7.6), (20, -6.4), (20.4, -4.4), (17, -4.6), (14, -2.6)]),
                (ink.deep, [(12, 6.4), (16.4, 8.4), (20.6, 7), (20.8, 5), (17, 5.2), (14, 3)]),
                (ink.pale, [(4.6, -5.4), (9.4, -5), (7.4, -2.6), (2, -2.4), (0.6, -4)]),
                (ink.pale, [(4.6, 6), (9.4, 5.4), (7.4, 2.8), (2, 2.8), (0.6, 4.6)]),
                (ink.mid, [(14.6, -1.6), (16, 0.4), (14.6, 2.6), (13.4, 0.4)]),
            ])
            place.fill(shine(tip: SIMD2(-5, 19 + beat * 5)), with: .color(ink.ridge))
            for level in [-5.2, 5.8] { place.disc(CGPoint(x: 12.8, y: level), 0.8, ink.pale) }
        }

        private static func wing(side: Double, tip: SIMD2<Double>) -> Path {
            Path { path in
                path.move(to: CGPoint(x: 13, y: 3 * side))
                path.addQuadCurve(to: CGPoint(x: tip.x, y: tip.y), control: CGPoint(x: 9, y: tip.y * 0.62))
                path.addQuadCurve(to: CGPoint(x: -11, y: 2 * side), control: CGPoint(x: -2, y: tip.y * 0.34))
                path.closeSubpath()
            }
        }

        private static func shine(tip: SIMD2<Double>) -> Path {
            Path { path in
                path.move(to: CGPoint(x: 8, y: 7))
                path.addQuadCurve(to: CGPoint(x: tip.x + 1.6, y: tip.y - 3), control: CGPoint(x: 6, y: tip.y * 0.62))
                path.addQuadCurve(to: CGPoint(x: 8, y: 7), control: CGPoint(x: 1, y: tip.y * 0.5))
            }
        }
    }
#endif
