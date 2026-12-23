#if os(iOS)
    import SwiftUI

    enum NativeSenegalScene {
        static let town: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 108, y: 29), radius: 13, ink)
            context.westAfricaPalm(206, base: 92, height: 66, lean: 3, ink)
            context.westAfricaCurve(
                ink.westAfricaSandShade, [(68, 118), (80, 101), (110, 96), (160, 94), (226, 92), (226, 112)])
            house(
                context, ink, .westAfrica(128, 66, 32, 34), wall: (ink.westAfricaSand, ink.westAfricaSandShade), bays: 3
            )
            house(context, ink, .westAfrica(190, 60, 30, 40), wall: (ink.westAfricaClay, ink.roof), bays: 3)
            house(context, ink, .westAfrica(156, 56, 36, 44), wall: (ink.pale, ink.stone), bays: 4)
        }

        private static func house(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect, wall: (Color, Color), bays: Int
        ) {
            let left = frame.minX, right = frame.maxX, top = frame.minY, width = frame.width
            let floor = top + 17, step = (width - 2) / Double(bays)
            context.westAfricaBox(wall.0, left, top, width, frame.height)
            context.westAfricaBox(wall.1, right - width * 0.18, top, width * 0.18, frame.height)
            for bay in 0..<bays {
                let edge = left + 1 + Double(bay) * step + (step - 4) / 2
                context.westAfricaBoxes(ink.leaf, [.westAfrica(edge - 1.6, top + 5, 7.2, 12)])
                context.westAfricaLancets(ink.deep, [.westAfrica(edge, top + 4.4, 4, 12.6)], pointed: false)
                context.westAfricaLancets(
                    ink.westAfricaThatchShade, [.westAfrica(edge - 0.8, floor + 5, 5.6, frame.maxY - floor - 5)],
                    pointed: false)
            }
            context.westAfricaBox(ink.westAfricaThatchShade, left - 2, floor, width + 2, 1.7)
            context.westAfricaBox(ink.westAfricaThatchShade, left - 2, floor - 6, width + 2, 1)
            context.westAfricaBoxes(
                ink.westAfricaThatchShade,
                (0..<(bays * 4)).map {
                    .westAfrica(left - 1.4 + Double($0) * width / Double(bays * 4), floor - 5.4, 0.8, 5.6)
                })
            context.westAfricaBoxes(
                ink.westAfricaThatchShade,
                (0...bays).map { .westAfrica(left - 1.8 + Double($0) * width / Double(bays), top, 1.1, 17) })
            context.westAfricaShape(
                ink.roof, [(left - 3.4, top + 1.6), (left + 3, top - 7), (right - 3, top - 7), (right + 2, top + 1.6)])
            context.westAfricaShape(
                ink.westAfricaClayShade,
                [
                    (right - width * 0.22, top + 1.6), (right - width * 0.3, top - 7), (right - 3, top - 7),
                    (right + 2, top + 1.6),
                ])
            context.westAfricaBoxes(
                ink.westAfricaClay,
                [.westAfrica(left + 3, top - 7.6, width - 6, 1.3), .westAfrica(left, top - 2.4, width * 0.66, 0.8)])
        }

        static let bridge: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.mid, [(30, 135), (50, 120), (76, 111), (110, 107), (160, 107), (226, 105), (226, 136)])
            context.westAfricaBoxes(
                ink.slope,
                [
                    .westAfrica(74, 116, 14, 1), .westAfrica(108, 113, 16, 1), .westAfrica(150, 114.4, 14, 1),
                    .westAfrica(188, 112.6, 16, 1), .westAfrica(92, 121, 12, 1),
                ])
            for pier in [78.0, 122, 166, 210] {
                context.westAfricaBox(ink.stone, pier - 4, 101, 8, 16)
                context.westAfricaBox(ink.slope, pier + 0.6, 101, 3.4, 16)
                context.westAfricaBox(ink.pale, pier - 5, 99.6, 10, 2.4)
                context.westAfricaBox(ink.slope, pier - 6, 116.6, 12, 1.2)
            }
            for index in 0..<4 { span(context, ink, 78 + Double(index) * 44) }
            context.westAfricaShape(ink.westAfricaSandShade, [(54, 121), (64, 100), (78, 98), (78, 116), (66, 118)])
            context.westAfricaBox(ink.deep, 64, 98, 156, 2.6)
            context.westAfricaBox(ink.ridge, 64, 96.6, 156, 1.4)
        }

        private static func span(_ context: GraphicsContext, _ ink: NativeCountryInk, _ left: Double) {
            func rise(_ part: Double) -> Double { 97 - 2.4 - 9.4 * (1 - pow(2 * part - 1, 2)) }
            var chord = Path(), web = Path()
            chord.move(to: CGPoint(x: left + 1, y: 97))
            for index in 0...16 {
                let part = Double(index) / 16
                chord.addLine(to: CGPoint(x: left + 1 + 42 * part, y: rise(part)))
            }
            chord.addLine(to: CGPoint(x: left + 43, y: 97))
            for index in 0..<8 {
                let first = Double(index) / 8, second = Double(index + 1) / 8
                web.move(to: CGPoint(x: left + 1 + 42 * second, y: 97))
                web.addLine(to: CGPoint(x: left + 1 + 42 * second, y: rise(second)))
                web.move(to: CGPoint(x: left + 1 + 42 * (index < 4 ? second : first), y: 97))
                web.addLine(
                    to: CGPoint(x: left + 1 + 42 * (index < 4 ? first : second), y: rise(index < 4 ? first : second)))
            }
            context.stroke(web, with: .color(ink.ridge), lineWidth: 0.9)
            context.stroke(chord, with: .color(ink.deep), style: StrokeStyle(lineWidth: 2, lineJoin: .round))
        }

        static let quay: NativeCountryDrawing = { context, ink in
            for (left, base, size, colors) in [
                (140.0, 126.0, 0.9, (ink.accent, ink.leaf)), (190, 123, 0.72, (ink.roof, ink.leaf)),
            ] {
                let boat = context.westAfricaLocal(left, base, scale: size)
                boat.westAfricaBox(ink.slope, -2, 0.4, 50, 1)
                boat.westAfricaCurve(
                    ink.ridge, [(-3, -11), (6, -6), (22, -5), (40, -6.4), (51, -13), (44, -4), (22, -2.6), (4, -3.4)])
                boat.westAfricaShape(
                    ink.pale,
                    [(-4, -11.4), (5, -5.6), (22, -4.4), (40, -5.6), (52, -13.4), (46, -2), (40, 1), (8, 1), (1, -2.4)])
                boat.westAfricaShape(
                    colors.0,
                    [
                        (-1.6, -7.8), (5, -4), (22, -2.8), (40, -4), (49.4, -8.6), (47.6, -5), (40, -1.8), (22, -0.8),
                        (4, -1.6),
                    ])
                for index in 0..<6 {
                    boat.westAfricaShape(
                        colors.1,
                        [
                            (7 + Double(index) * 5.6, -1.4), (9.4 + Double(index) * 5.6, -3.6),
                            (11.8 + Double(index) * 5.6, -1.4),
                        ])
                }
            }
            context.westAfricaShape(ink.westAfricaSandShade, [(20, 131), (38, 126.4), (112, 125.6), (124, 131)])
            context.westAfricaShape(ink.westAfricaSand, [(26, 131), (40, 127.6), (110, 127), (120, 131)])
            context.westAfricaGrass(ink.leaf, [(104, 128, 6), (112, 130, 7)])
            context.ground(ink)
        }

        static let pelicans: NativeCountryTravel = { context, ink, travel in
            pelican(context.westAfricaLocal(3 + 41 * travel, 124 - 33 * travel, scale: 0.7), ink, travel + 0.06)
            pelican(context.westAfricaLocal(16 + 52 * travel, 108 - 46 * travel), ink, travel)
        }

        private static func pelican(_ bird: GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let beat = sin(travel * 9 * .pi + 0.9), tip = -15 * beat - 3
            bird.westAfricaCurve(
                ink.slope, [(10, -3), (5, tip * 0.6), (-1, tip * 0.96), (7, tip * 0.8), (16, tip * 0.4), (18, -3)])
            bird.westAfricaShape(ink.accent, [(4, 1.4), (-2, 2.6), (-3, 4), (5, 3.4)])
            bird.westAfricaCurve(
                ink.pale, [(0, 0), (6, -3.6), (14, -5), (22, -4), (25, -1), (21, 3), (12, 4.6), (5, 3)])
            bird.westAfricaCurve(ink.stone, [(5, 2.6), (12, 2.4), (20, 1.4), (17, 3.8), (11, 4.6)])
            bird.westAfricaCurve(
                ink.pale,
                [
                    (20, -3.4), (24, -8), (24, -12.6), (28, -14.6), (31, -12.4), (29.6, -9.6), (27.6, -8), (26, -1.4),
                    (22, 1),
                ])
            bird.westAfricaCurve(ink.accent, [(29, -10.6), (36, -8.4), (44, -6), (38, -4), (32, -4.6), (29, -7.4)])
            bird.westAfricaCurve(
                ink.westAfricaThatchShade, [(29.4, -12), (37, -9.6), (45, -6.4), (44, -5.6), (36, -8.2), (29, -10)])
            bird.westAfricaDots(ink.ground, [(28.4, -12.2, 0.8)])
            bird.westAfricaCurve(
                ink.haze, [(9, -2.4), (4, tip * 0.7), (-3, tip * 1.1), (8, tip * 0.92), (17, tip * 0.5), (20.6, -2.4)])
            bird.westAfricaCurve(
                ink.ground, [(3.2, tip * 0.78), (-3, tip * 1.1), (8, tip * 0.94), (14, tip * 0.7), (8, tip * 0.7)])
        }
    }
#endif
