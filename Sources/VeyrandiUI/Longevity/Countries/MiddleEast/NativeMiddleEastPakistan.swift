#if os(iOS)
    import SwiftUI

    enum NativePakistanScene {
        static let cones: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([
                (
                    ink.haze,
                    [(60, 134), (80, 104), (92, 98), (104, 80), (112, 84), (124, 66), (132, 70), (224, 60), (224, 134)]
                )
            ])
            for (tip, left, right, foot) in [
                (SIMD2(208.0, 24.0), 194.0, 230.0, 118.0), (SIMD2(188.0, 12.0), 172.0, 204.0, 118.0),
                (SIMD2(164.0, 20.0), 148.0, 182.0, 118.0), (SIMD2(178.0, 34.0), 162.0, 198.0, 120.0),
                (SIMD2(147.0, 32.0), 130.0, 164.0, 120.0), (SIMD2(198.0, 42.0), 180.0, 218.0, 120.0),
                (SIMD2(130.0, 50.0), 114.0, 148.0, 120.0), (SIMD2(156.0, 50.0), 138.0, 176.0, 121.0),
                (SIMD2(114.0, 68.0), 96.0, 132.0, 121.0),
                (SIMD2(216.0, 56.0), 196.0, 238.0, 121.0), (SIMD2(99.0, 86.0), 80.0, 118.0, 121.0),
            ] { spire(context, ink, tip, [left, right, foot]) }
        }

        static let valley: NativeCountryDrawing = { context, ink in
            let green = ink.middleEastGreen
            context.middleEastPaint([
                (
                    ink.stone,
                    [
                        (72, 124), (88, 108), (99, 100), (112, 108), (124, 100), (138, 109), (152, 101), (168, 110),
                        (184, 102), (200, 110), (224, 102), (224, 126),
                    ]
                ),
                (ink.haze, [(88, 108), (99, 100), (98, 112), (84, 122)]),
                (ink.haze, [(114, 107), (124, 100), (122, 112), (108, 122)]),
                (ink.haze, [(141, 108), (152, 101), (150, 113), (136, 122)]),
                (ink.haze, [(172, 108), (184, 102), (182, 113), (168, 122)]),
            ])
            context.middleEastMold([
                (green.dark, [(66, 138), (90, 119), (130, 115), (180, 116), (232, 113), (240, 138)]),
                (green.shade, [(80, 138), (104, 121), (150, 118), (200, 119), (236, 117), (240, 138)]),
            ])
            for (place, base, height, gold) in [
                (106.0, 121.0, 22.0, false), (113.0, 121.0, 28.0, true), (120.0, 121.0, 20.0, false),
                (150.0, 120.0, 21.0, true), (157.0, 120.0, 27.0, false), (190.0, 120.0, 24.0, false),
                (197.0, 120.0, 32.0, true),
                (205.0, 120.0, 26.0, false), (213.0, 120.0, 34.0, true),
            ] {
                context.middleEastFlame(
                    [place, base], width: height * 0.26, height: height,
                    gold
                        ? NativeMiddleEastTone(
                            light: ink.middleEastSand.base, base: ink.accent, shade: ink.roof, dark: ink.roof) : green)
            }
            for (left, top, width) in [(126.0, 111.0, 10.0), (137.0, 113.0, 9.0), (168.0, 111.0, 12.0)] {
                context.middleEastBoxes(ink.middleEastSand.light, [[left, top, width * 0.7, 8]])
                context.middleEastBoxes(
                    ink.middleEastSand.shade,
                    [[left + width * 0.7, top, width * 0.3, 8], [left - 0.6, top - 1, width + 1.2, 1.6]])
                context.middleEastBoxes(
                    ink.ridge, [[left + 1.6, top + 3, 1.8, 2.4], [left + width * 0.42, top + 3, 1.8, 5]])
            }
        }

        static let road: NativeCountryDrawing = { context, ink in
            let green = ink.middleEastGreen
            context.middleEastMold([
                (green.base, [(28, 138), (60, 122), (104, 119.6), (150, 120.4), (200, 119), (236, 119), (240, 138)]),
                (ink.slope, [(4, 138), (30, 126), (70, 123.4), (130, 123.4), (236, 122.4), (240, 138)]),
                (ink.mid, [(10, 138), (34, 127.4), (74, 125), (130, 125), (236, 124.4), (240, 138)]),
            ])
            for left in stride(from: 30.0, to: 220, by: 17) {
                context.middleEastPaint([
                    (ink.pale, [(left, 128), (left + 8, 127.6), (left + 9, 128.6), (left + 1, 129)])
                ])
            }
            for left in stride(from: 104.0, to: 222, by: 14) {
                context.middleEastBoxes(ink.pale, [[left, 118.6, 3.4, 5.4]])
                context.middleEastBoxes(ink.roof, [[left, 118.6, 3.4, 1.8]])
            }
            for (spot, width, height) in [
                (SIMD2(98.0, 124.0), 12.0, 6.0), (SIMD2(144.0, 123.0), 12.0, 5.0), (SIMD2(218.0, 123.0), 14.0, 8.0),
            ] { context.middleEastClump(spot, width: width, height: height, green) }
            context.ground(ink)
        }

        static func truck(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 2 + 34 * travel
            NativeMiddleEastTruck.drive(
                context.middleEastPlaced(left, 129, scale: 0.94), ink, roll: 34 * travel / (0.94 * 4.6),
                bounce: sin(travel * 40) * 0.35)
        }

        private static func spire(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ tip: SIMD2<Double>, _ base: SIMD3<Double>
        ) {
            let slate = ink.middleEastSlate, run = base.z - tip.y, west = tip.x - base.x, east = base.y - tip.x
            func spot(_ side: Double, _ down: Double) -> (Double, Double) {
                (tip.x + (side < 0 ? west : east) * side * down, tip.y + run * down)
            }
            let edge = [
                (tip.x, tip.y), spot(0.62, 0.13), spot(0.9, 0.2), spot(0.8, 0.31), spot(1, 0.46), spot(0.92, 0.6),
                spot(1, 1), spot(-1, 1), spot(-0.9, 0.62), spot(-1, 0.48), spot(-0.76, 0.34), spot(-0.92, 0.22),
                spot(-0.56, 0.13),
            ]
            context.middleEastInside(.polygon(edge), slate.base) { inner in
                inner.middleEastPaint([
                    (
                        slate.light,
                        [
                            (tip.x, tip.y), spot(-0.1, 0.24), spot(-0.4, 0.4), spot(-0.16, 0.62), spot(-0.5, 1),
                            spot(-1.1, 1), spot(-1.1, 0.2),
                        ]
                    ),
                    (
                        slate.shade,
                        [
                            (tip.x, tip.y), spot(0.22, 0.26), spot(0.1, 0.44), spot(0.4, 0.66), spot(0.26, 1),
                            spot(1.1, 1), spot(1.2, 0.2),
                        ]
                    ),
                    (
                        ink.pale,
                        [
                            (tip.x, tip.y), spot(-0.7, 0.17), spot(-0.3, 0.19), spot(-0.2, 0.3), spot(0.1, 0.17),
                            spot(0.5, 0.22), spot(0.6, 0.12),
                        ]
                    ),
                    (slate.dark, [spot(0.5, 0.4), spot(0.62, 0.5), spot(0.52, 0.72), spot(0.44, 0.56)]),
                    (slate.shade, [spot(-0.56, 0.44), spot(-0.44, 0.54), spot(-0.56, 0.8), spot(-0.64, 0.6)]),
                ])
            }
        }
    }

    enum NativeMiddleEastTruck {
        static func drive(_ place: GraphicsContext, _ ink: NativeCountryInk, roll: Double, bounce: Double) {
            var body = place
            body.translateBy(x: 0, y: bounce)
            body.middleEastBoxes(ink.deep, [[3, -8, 52, 3.4]])
            var chains = Path()
            for left in stride(from: 4.0, to: 56, by: 2.6) {
                chains.move(to: CGPoint(x: left, y: -5))
                chains.addLine(to: CGPoint(x: left + sin(roll * 2 + left) * 0.7, y: -1.4))
            }
            body.stroke(chains, with: .color(ink.stone), style: StrokeStyle(lineWidth: 0.7, lineCap: .round))
            cargo(body, ink)
            bed(body, ink)
            cab(body, ink)
            for center in [11.0, 21.6, 49] {
                place.disc(CGPoint(x: center, y: -4.6), 4.6, ink.deep)
                place.disc(CGPoint(x: center, y: -4.6), 2.6, ink.accent)
                var spokes = Path()
                for step in 0..<3 {
                    let angle = roll + Double(step) * .pi / 3, tip = SIMD2(cos(angle), sin(angle)) * 2.5
                    spokes.move(to: CGPoint(x: center - tip.x, y: -4.6 - tip.y))
                    spokes.addLine(to: CGPoint(x: center + tip.x, y: -4.6 + tip.y))
                }
                place.stroke(spokes, with: .color(ink.roof), lineWidth: 1)
            }
        }

        private static func bed(_ body: GraphicsContext, _ ink: NativeCountryInk) {
            body.middleEastPaint([
                (ink.roof, [(1, -31), (39, -31), (39, -8), (1, -8)]),
                (ink.accent, [(0, -33), (40, -33), (39.4, -30.6), (0.6, -30.6)]),
                (ink.middleEastClay.shade, [(1, -10.6), (39, -10.6), (39, -8), (1, -8)]),
            ])
            var panels = Path(), petals = Path(), cores = Path(), gems = Path()
            for index in 0..<4 {
                let left = 2.4 + Double(index) * 9.2
                panels.addRect(CGRect(x: left, y: -29.4, width: 8, height: 9.4))
                gems.addPath(.polygon([(left, -14.6), (left + 4, -18.6), (left + 8, -14.6), (left + 4, -11.2)]))
                for step in 0..<4 {
                    let angle = Double(step) * .pi / 2 + .pi / 4
                    petals.addEllipse(
                        in: CGRect(
                            x: left + 4 + cos(angle) * 2 - 1.5, y: -24.7 + sin(angle) * 2 - 1.5, width: 3, height: 3))
                }
                cores.addEllipse(in: CGRect(x: left + 3, y: -25.7, width: 2, height: 2))
                cores.addEllipse(in: CGRect(x: left + 2.9, y: -16, width: 2.2, height: 2.2))
            }
            body.fill(panels, with: .color(ink.leaf))
            body.fill(gems, with: .color(ink.pale))
            body.fill(petals, with: .color(ink.pale))
            body.fill(cores, with: .color(ink.accent))
        }

        private static func cargo(_ body: GraphicsContext, _ ink: NativeCountryInk) {
            let sack = ink.middleEastSand
            for (left, base, width) in [
                (4.0, -32.6, 12.0), (15.0, -32.6, 12.0), (26.0, -32.6, 11.0), (9.0, -37.0, 12.0), (20.0, -37.0, 11.0),
            ] {
                body.middleEastMold([
                    (
                        sack.base,
                        [
                            (left, base), (left - 0.6, base - 3), (left + 2, base - 5.4),
                            (left + width - 2, base - 5.4), (left + width + 0.6, base - 3), (left + width, base),
                        ]
                    ),
                    (
                        sack.shade,
                        [
                            (left + width * 0.4, base), (left + width * 0.6, base - 2.4),
                            (left + width + 0.4, base - 3), (left + width, base),
                        ]
                    ),
                ])
            }
            for left in [13.0, 27] {
                body.middleEastLine(sack.dark, 0.9, [(left - 4, -32), (left, -42), (left + 5, -32)])
            }
        }

        private static func cab(_ body: GraphicsContext, _ ink: NativeCountryInk) {
            body.middleEastPaint([
                (ink.leaf, [(40, -26), (54, -26), (56.4, -16), (57, -6), (40, -6)]),
                (ink.deep, [(44, -24), (53, -24), (55, -17), (44, -17)]),
                (ink.haze, [(44, -24), (49, -24), (46.4, -17), (44, -17)]),
                (ink.accent, [(40, -14.6), (57, -14.6), (57.2, -12.4), (40, -12.4)]),
                (ink.pale, [(42, -11), (50, -11), (50, -8), (42, -8)]),
                (ink.roof, [(55, -10), (59, -10), (59, -5.4), (55, -5.4)]),
            ])
            body.middleEastPaint([
                (
                    ink.accent,
                    [
                        (39, -25.6), (38, -43), (42, -46.4), (46, -43.4), (50.6, -47.6), (55, -43.8), (59.4, -46.4),
                        (63.4, -42.6), (58.6, -30), (56, -25.6),
                    ]
                ),
                (ink.roof, [(41, -27.8), (40.4, -40.6), (60.6, -40.6), (56.8, -30.6), (54.8, -27.8)]),
                (ink.leaf, [(42.4, -29.4), (42, -38.8), (58, -38.8), (55, -31.2), (54, -29.4)]),
                (ink.pale, [(44, -34), (47, -37.4), (50, -34), (47, -30.6)]),
                (ink.pale, [(50.4, -34), (53, -37), (55.6, -34), (53, -31)]),
            ])
            for spot in [(47.0, -34.0), (53.0, -34.0)] { body.disc(CGPoint(x: spot.0, y: spot.1), 1.1, ink.accent) }
            body.disc(CGPoint(x: 57, y: -11.6), 1.3, ink.pale)
        }
    }
#endif
