#if os(iOS)
    import SwiftUI

    enum NativeSyriaScene {
        static let town: NativeCountryDrawing = { context, ink in
            let sand = ink.middleEastSand, green = ink.middleEastGreen
            for (left, top, width) in [
                (78.0, 96.0, 16.0), (92.0, 88.0, 18.0), (108.0, 82.0, 16.0), (124.0, 88.0, 16.0),
            ] {
                context.middleEastDome(
                    CGPoint(x: left + width * 0.5, y: top + 0.6), width: width * 0.72, height: width * 0.4, ink.pale,
                    ink.stone)
                context.middleEastBoxes(ink.haze, [[left, top, width * 0.7, 118 - top]])
                context.middleEastBoxes(
                    ink.stone,
                    [[left + width * 0.7, top, width * 0.3, 118 - top], [left - 0.4, top - 0.8, width + 0.8, 1.6]])
                context.middleEastArches(ink.slope, [left + 1.4, top + 4, width * 0.6, 5.4], count: 2, rise: 1.6)
            }
            for (place, height) in [(86.0, 30.0), (140.0, 42.0), (76.0, 20.0)] {
                context.middleEastFlame([place, 118], width: height * 0.24, height: height, green)
            }
            context.middleEastBoxes(sand.shade, [[196, 40, 28, 80]])
            for top in stride(from: 45.0, to: 116, by: 7) {
                context.middleEastBoxes(sand.dark, [[199 + (top - 45).truncatingRemainder(dividingBy: 14), top, 6, 1]])
            }
        }

        static let aqueduct: NativeCountryDrawing = { context, ink in
            let sand = ink.middleEastSand
            pier(context, sand, [168, 60], [30, 122])
            pier(context, sand, [112, 92], [17, 122])
            context.middleEastBoxes(sand.base, [[190, 24, 34, 98]])
            context.middleEastBoxes(sand.light, [[188.6, 22, 36, 2.6], [190, 62, 34, 1.6]])
            context.middleEastBoxes(sand.dark, [[190, 24.6, 34, 1.4]])
            for (top, height) in [(31.0, 28.0), (68.0, 54.0)] {
                for left in [193.0, 209.6] {
                    context.fill(
                        .middleEastArch([left - 1.4, top - 1.6, 14.6, height], rise: 7.4), with: .color(sand.light))
                    context.fill(.middleEastArch([left, top, 11.8, height], rise: 6), with: .color(ink.slope))
                    context.fill(.middleEastArch([left, top, 3.4, height], rise: 3), with: .color(sand.dark))
                }
            }
        }

        static let river: NativeCountryDrawing = { context, ink in
            let green = ink.middleEastGreen, sand = ink.middleEastSand
            context.middleEastPaint([
                (sand.shade, [(70, 122), (76, 116), (138, 116), (138, 122)]),
                (sand.light, [(75, 115.4), (138, 115.4), (138, 117), (74, 117)]),
            ])
            for (spot, width, height) in [
                (SIMD2(84.0, 117.0), 16.0, 8.0), (SIMD2(130.0, 117.0), 14.0, 7.0), (SIMD2(216.0, 119.0), 22.0, 14.0),
            ] { context.middleEastClump(spot, width: width, height: height, green) }
            context.middleEastSea(top: 118, from: 10, ink)
            for (center, width) in [(168.0, 62.0), (112.0, 34.0)] {
                for step in 0..<3 {
                    context.middleEastSwell(
                        ink.ridge,
                        [
                            [
                                center - width / 2 + Double(step) * 6, 121.4 + Double(step) * 2.6,
                                width - Double(step) * 12,
                            ]
                        ], height: 1.4)
                }
            }
            context.middleEastSwell(ink.slope, [[44, 123.6, 18], [76, 126.6, 20], [196, 125, 18]])
            context.middleEastSwell(
                ink.pale, [[60, 128.4, 10], [94, 121.4, 9], [136, 126, 10], [186, 128.6, 10]], height: 1.1)
            for (place, size) in [(72.0, 0.8), (79.0, 1.0), (207.0, 1.1), (216.0, 1.3)] {
                let spot = context.middleEastPlaced(place, 130, scale: size)
                for lean in [-4.6, -1.6, 1.6, 4.4] {
                    spot.middleEastPaint([
                        (
                            lean < 0 ? green.shade : green.light,
                            [(lean * 0.2 - 1, 0), (lean, -13 + abs(lean) * 0.8), (lean * 0.2 + 1, 0)]
                        )
                    ])
                }
            }
            context.ground(ink)
        }

        static func wheels(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var dry = context
            dry.clip(to: Path(CGRect(x: 0, y: 0, width: 220, height: 119.4)))
            noria(dry, ink, [168, 66], radius: 48, turn: travel * 1.1)
            noria(dry, ink, [112, 95], radius: 25, turn: 0.3 - travel * 1.5)
            context.middleEastSwell(ink.pale, [[140, 119.6, 24], [166, 119, 28], [98, 119.4, 28]], height: 2)
            var drops = Path()
            for index in 0..<12 {
                let fall = (travel * 3 + Double(index) * 0.29).truncatingRemainder(dividingBy: 1),
                    left = 193 + Double(index % 4) * 2.2
                drops.addEllipse(in: CGRect(x: left, y: 26 + fall * 88, width: 1.5, height: 4))
            }
            dry.fill(drops, with: .color(ink.pale))
            for (index, start) in [SIMD2(25.0, 94.0), SIMD2(49.0, 70.0)].enumerated() {
                var place = context.middleEastPlaced(
                    start.x + 40 * NativeMiddleEastWing.glide(travel),
                    start.y - 42 * travel + 5 * sin(travel * .pi * 2 + Double(index)),
                    scale: index == 0 ? 0.92 : 0.74)
                place.rotate(by: .degrees(-20 + 14 * travel))
                NativeMiddleEastFlyers.swallow(
                    place, ink, NativeMiddleEastWing.beat(travel - Double(index) * 0.066, count: 7.5))
            }
        }

        private static func pier(
            _ context: GraphicsContext, _ sand: NativeMiddleEastTone, _ top: SIMD2<Double>, _ base: SIMD2<Double>
        ) {
            let step = (base.y - top.y) / 6
            for index in 0..<6 {
                let half = 5 + (base.x - 5) * Double(index) / 5, level = top.y + step * Double(index)
                context.middleEastBoxes(sand.base, [[top.x - half, level, half * 1.4, step + 0.4]])
                context.middleEastBoxes(sand.shade, [[top.x + half * 0.4, level, half * 0.6, step + 0.4]])
                context.middleEastBoxes(sand.light, [[top.x - half, level, half * 1.4, 1.2]])
                context.middleEastBoxes(sand.dark, [[top.x - half * 0.5, level + step * 0.6, half * 0.4, 0.9]])
            }
        }

        private static func noria(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ hub: SIMD2<Double>, radius: Double, turn: Double
        ) {
            let wood = ink.middleEastClay, center = CGPoint(x: hub.x, y: hub.y), count = radius > 30 ? 28 : 18
            func spot(_ angle: Double, _ reach: Double) -> CGPoint {
                CGPoint(x: hub.x + cos(angle) * reach, y: hub.y + sin(angle) * reach)
            }
            var spokes = Path(), braces = Path(), paddles = Path()
            for index in 0..<count {
                let angle = turn + Double(index) * 2 * .pi / Double(count), wide = 1.3 / radius
                paddles.addPath(
                    Path { path in
                        path.addLines([
                            spot(angle - wide, radius - 10), spot(angle + wide, radius - 10),
                            spot(angle + wide, radius),
                            spot(angle - wide, radius),
                        ])
                        path.closeSubpath()
                    })
                spokes.move(to: spot(angle + 2.4, radius * 0.1))
                spokes.addLine(to: spot(angle, radius - 9))
                guard index.isMultiple(of: 2) else { continue }
                braces.move(to: spot(angle, radius * 0.46))
                braces.addLine(to: spot(angle + 4 * .pi / Double(count), radius * 0.46))
            }
            let line = radius > 30 ? 1.3 : 1
            context.stroke(spokes, with: .color(wood.shade), lineWidth: line)
            context.stroke(braces, with: .color(wood.dark), lineWidth: line)
            for (reach, width, color) in [
                (radius - 8, radius * 0.15, wood.dark), (radius - 4.4, 1.6, wood.shade),
                (radius - 11.4, 1.4, wood.shade),
            ] {
                context.stroke(
                    Path(ellipseIn: CGRect(x: hub.x - reach, y: hub.y - reach, width: reach * 2, height: reach * 2)),
                    with: .color(color), lineWidth: width)
            }
            context.fill(paddles, with: .color(wood.base))
            context.disc(center, radius * 0.11, wood.dark)
            context.disc(center, radius * 0.05, ink.stone)
        }
    }
#endif
