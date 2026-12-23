#if os(iOS)
    import SwiftUI

    enum NativeSaintHelenaScene {
        static let ladder: NativeCountryDrawing = { context, ink in
            var hill = context
            hill.clip(
                to: .polygon(
                    [
                        (100, 122), (110, 106), (118, 98), (128, 90), (136, 78), (148, 68), (156, 54), (168, 44),
                        (174, 32), (182, 24), (186, 15.6), (198, 14),
                        (224, 13), (224, 122),
                    ]))
            hill.westAfricaBox(ink.westAfricaThatch, 96, 8, 130, 116)
            hill.westAfricaShape(
                ink.westAfricaThatchShade,
                [(206, 8), (226, 8), (226, 124), (176, 124), (186, 96), (192, 74), (198, 50)])
            for band in 0..<7 {
                let top = 27 + Double(band) * 13
                hill.westAfricaShape(
                    band.isMultiple(of: 2) ? ink.westAfricaClayShade : ink.westAfricaSandShade,
                    [
                        (96, top + 3), (150, top - 1), (200, top - 3), (226, top - 7), (226, top - 4.6),
                        (200, top - 0.4), (150, top + 1.8), (96, top + 5.4),
                    ])
            }
            context.westAfricaBoxes(ink.pale, [.westAfrica(200, 7, 13, 7.4), .westAfrica(213, 5, 8, 9)])
            context.westAfricaBoxes(ink.slope, [.westAfrica(199, 6, 14.4, 1.4), .westAfrica(212.4, 4, 8, 1.4)])
            context.westAfricaBoxes(
                ink.deep, [.westAfrica(202, 9.4, 2, 2.6), .westAfrica(206, 9.4, 2, 2.6), .westAfrica(215.4, 8, 2, 2.8)])
            context.westAfricaShape(ink.stone, [(143, 112), (190.6, 17), (199.4, 17), (155, 112)])
            context.westAfricaShape(ink.pale, [(145.6, 112), (192, 17), (198, 17), (152.4, 112)])
            var steps = Path()
            for step in 0..<38 {
                let part = Double(step) / 38, left = 146.4 + part * 46, top = 110.4 - part * 93
                steps.addRect(.westAfrica(left, top, 6 - part * 0.6, 0.9))
            }
            context.fill(steps, with: .color(ink.mid))
            context.westAfricaShape(ink.westAfricaSand, [(141.6, 112), (190, 17), (191.4, 17), (144, 112)])
            context.westAfricaShape(ink.ridge, [(154, 112), (198.6, 17), (200, 17), (156.6, 112)])
        }

        static let town: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaMeadow, [(40, 134), (62, 120), (90, 113), (130, 110), (180, 109), (226, 107), (226, 134)])
            church(context, ink)
            georgian(
                context, ink, .westAfrica(126, 91, 30, 28), wall: (ink.westAfricaSand, ink.westAfricaSandShade), bays: 4
            )
            georgian(context, ink, .westAfrica(186, 89, 34, 30), wall: (ink.westAfricaClay, ink.roof), bays: 5)
            georgian(context, ink, .westAfrica(154, 94, 34, 26), wall: (ink.pale, ink.stone), bays: 5)
        }

        private static func church(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westAfricaShape(ink.mid, [(100, 86), (128, 86), (130, 96), (98, 96)])
            context.westAfricaBox(ink.pale, 100, 95, 30, 24)
            context.westAfricaLancets(
                ink.deep, (0..<3).map { .westAfrica(110 + Double($0) * 6.6, 99, 3.6, 11) }, pointed: false)
            context.westAfricaBox(ink.pale, 91, 74, 15, 45)
            context.westAfricaBox(ink.stone, 101, 74, 5, 45)
            context.westAfricaBoxes(ink.slope, [.westAfrica(90, 73, 17, 1.8), .westAfrica(90, 90, 17, 1.4)])
            context.westAfricaBoxes(
                ink.pale,
                [
                    .westAfrica(90, 69.6, 3, 4), .westAfrica(95, 69.6, 3, 4), .westAfrica(99.4, 69.6, 3, 4),
                    .westAfrica(104, 69.6, 3, 4),
                ])
            context.westAfricaShape(ink.mid, [(94, 73), (98.4, 46), (103, 73)])
            context.westAfricaShape(ink.ridge, [(99.6, 73), (98.4, 46), (103, 73)])
            context.westAfricaBoxes(ink.mid, [.westAfrica(97.9, 41, 1, 6), .westAfrica(96.4, 42.6, 4, 1)])
            context.westAfricaLancets(
                ink.deep, [.westAfrica(95.6, 77, 5, 9), .westAfrica(95.4, 104, 5.6, 15)], pointed: false)
            context.westAfricaDots(ink.deep, [(98, 97, 2.4)])
        }

        private static func georgian(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect, wall: (Color, Color), bays: Int
        ) {
            let left = frame.minX, top = frame.minY, width = frame.width, step = (width - 2) / Double(bays)
            context.westAfricaBox(wall.0, left, top, width, frame.height)
            context.westAfricaBox(wall.1, left + width * 0.82, top, width * 0.18, frame.height)
            for bay in 0..<bays {
                let edge = left + 1 + Double(bay) * step + (step - 3.6) / 2
                for (row, high) in [(5.0, 7.0), (frame.height - 11, 8.0)] {
                    let door = bay == bays / 2 && row > 6
                    context.westAfricaBox(ink.pale, edge - 0.7, top + row - 0.8, 5, high + (door ? 3.8 : 1.6))
                    context.westAfricaBox(door ? ink.leaf : ink.deep, edge, top + row, 3.6, high + (door ? 3 : 0))
                    if !door { context.westAfricaBox(ink.pale, edge, top + row + high / 2, 3.6, 0.8) }
                }
            }
            context.westAfricaBox(ink.slope, left - 1, top + frame.height * 0.52, width + 1, 1.2)
            context.westAfricaShape(
                ink.mid,
                [
                    (left - 1.6, top + 0.6), (left + 3, top - 6), (left + width - 3, top - 6),
                    (left + width + 1.6, top + 0.6),
                ])
            context.westAfricaShape(
                ink.ridge,
                [
                    (left + width * 0.78, top + 0.6), (left + width * 0.72, top - 6), (left + width - 3, top - 6),
                    (left + width + 1.6, top + 0.6),
                ])
            context.westAfricaBoxes(ink.pale, [.westAfrica(left - 1.6, top, width + 3.2, 1.4)])
            context.westAfricaBoxes(
                ink.roof, [.westAfrica(left + 6, top - 9.6, 3.4, 5), .westAfrica(left + width - 11, top - 9.6, 3.4, 5)])
        }

        static let lawn: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaMeadow,
                [(20, 135), (50, 126), (90, 121.6), (140, 121), (190, 121.6), (226, 120), (226, 136)])
            context.westAfricaCurve(ink.leaf, [(110, 135), (150, 126.4), (190, 126), (226, 124.4), (226, 136)])
            context.westAfricaFoliage(ink, [(142, 122.6, 4.6), (150, 121.4, 5), (206, 122, 5.4), (217, 120.4, 6.4)])
            context.westAfricaDots(
                ink.pale,
                [
                    (140, 120.6, 0.9), (145, 122.4, 0.9), (151, 119, 0.9), (205, 119.6, 0.9), (214, 118, 0.9),
                    (219, 120.4, 0.9),
                ])
            context.westAfricaGrass(
                ink.westAfricaForest, [(128, 129.6, 6), (166, 130, 7), (180, 130, 5), (198, 130, 6)])
            context.ground(ink)
        }

        static let tortoise: NativeCountryTravel = { context, ink, travel in
            let elder = context.westAfricaLocal(7 + 36 * travel, 129)
            let skin = ink.stone.mix(with: ink.westAfricaThatchShade, by: 0.45), reach = sin(travel * 4 * .pi)
            elder.westAfricaWalk(
                ink.westAfricaHide, hoof: ink.ground, [(10.6, -7, 2.4), (27, -7, -0.9)], width: 4.6, travel)
            elder.westAfricaCurve(skin, [(3, -7), (0.4, -5.4), (-0.6, -2.8), (3, -4)])
            elder.westAfricaCurve(
                skin,
                [
                    (27, -10), (32, -12), (36, -16 - reach), (38, -20 - reach), (42.4, -20.4 - reach),
                    (45, -16.6 - reach), (44, -14 - reach), (40.6, -13.6 - reach), (38, -9), (32, -6),
                ])
            elder.westAfricaLine(ink.westAfricaHide, 0.8, [(40.6, -14.8 - reach), (44.6, -15 - reach)])
            elder.westAfricaDots(ink.ground, [(41.6, -17.2 - reach, 0.8)])
            elder.westAfricaLine(ink.westAfricaHide, 0.8, [(33, -9.4), (35.4, -7.4)])
            elder.westAfricaCurve(
                ink.westAfricaHide,
                [
                    (0.4, -6), (1.6, -12), (6, -17.6), (12, -20.8), (20, -21), (27, -18), (32, -12.6), (34.4, -7.6),
                    (31, -5),
                    (16, -4), (4, -4),
                ])
            for (left, top, wide, high) in [
                (6.0, -17.0, 7.4, 6.4), (14, -19.4, 8, 7), (23, -17.6, 6.8, 6.6), (2.8, -10, 6, 4.4), (10, -10.8, 7, 5),
                (18, -11, 7, 5.2), (26, -10.2, 6, 4.4),
            ] {
                elder.westAfricaShape(
                    ink.westAfricaThatchShade,
                    [
                        (left + wide * 0.24, top), (left + wide * 0.8, top + 0.2), (left + wide, top + high * 0.5),
                        (left + wide * 0.84, top + high),
                        (left + wide * 0.16, top + high), (left, top + high * 0.5),
                    ])
                elder.westAfricaOval(ink.westAfricaThatch, left + wide * 0.3, top + high * 0.28, wide * 0.4, high * 0.4)
            }
            elder.westAfricaBoxes(ink.westAfricaThatch, (0..<7).map { .westAfrica(4 + Double($0) * 4, -6, 2.6, 1.3) })
            elder.westAfricaWalk(skin, hoof: ink.ground, [(7, -8, -0.8), (30, -8, 0.8)], width: 5.2, travel)
        }
    }
#endif
