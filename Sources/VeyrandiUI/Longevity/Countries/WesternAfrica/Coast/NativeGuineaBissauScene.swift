#if os(iOS)
    import SwiftUI

    enum NativeGuineaBissauScene {
        static let kapok: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaMeadow,
                [(34, 134), (48, 116), (66, 103), (92, 95), (130, 92), (170, 90), (226, 88), (226, 120), (120, 124)])
            context.westAfricaFoliage(
                ink, [(70, 102, 6), (80, 98, 7), (92, 94, 7), (103, 90, 7), (208, 84, 9), (219, 80, 9)])
            context.westAfricaPalm(108, base: 98, height: 60, lean: -7, ink)
            context.westAfricaCurve(
                ink.stone,
                [
                    (182, 92), (189, 80), (191, 62), (190, 44), (195, 42), (200, 44), (200, 62), (203, 80), (212, 92),
                    (200, 90), (196, 92), (191, 90),
                ])
            context.westAfricaCurve(
                ink.slope, [(198, 44), (200.6, 44), (200.6, 62), (204, 80), (213, 92), (203, 90), (199, 70)])
            for (tip, reach) in [((168.0, 38.0), 2.2), ((180, 28), 2), ((214, 30), 2.2), ((222, 44), 2)] {
                context.westAfricaLine(ink.stone, reach, [(195, 54), ((195 + tip.0) / 2, tip.1 + 9), tip])
            }
            context.westAfricaFoliage(
                ink,
                [
                    (158, 40, 7), (170, 33, 9), (182, 25, 10), (196, 21, 11), (211, 25, 10), (222, 35, 9), (188, 36, 7),
                    (206, 37, 8), (176, 43, 5),
                ])
        }

        static let hall: NativeCountryDrawing = { context, ink in
            context.westAfricaBox(ink.stone, 96, 82, 124, 28)
            context.westAfricaBox(ink.slope, 96, 104, 124, 6)
            for left in [99.0, 203] {
                context.westAfricaBoxes(ink.pale, [.westAfrica(left - 1, 86.4, 14, 16.4)])
                context.westAfricaBoxes(ink.deep, (0..<3).map { .westAfrica(left + 0.4 + Double($0) * 4.2, 88, 3, 14) })
            }
            context.westAfricaShape(ink.roof, [(92, 82), (100, 71), (220, 71), (220, 82)])
            context.westAfricaShape(ink.westAfricaClay, [(100, 71), (220, 71), (220, 73), (98.6, 73)])
            context.westAfricaBoxes(
                ink.westAfricaClayShade, (0..<4).map { .westAfrica(99 + Double($0) * 4.6, 74, 0.8, 8) })
            context.westAfricaBoxes(
                ink.westAfricaClayShade, (0..<5).map { .westAfrica(201 + Double($0) * 4.4, 74, 0.8, 8) })
            context.westAfricaBox(ink.ridge, 117, 80, 82, 29)
            context.westAfricaLancets(
                ink.ground, (0..<5).map { .westAfrica(122 + Double($0) * 15.6, 88, 8, 21) }, pointed: false)
            for column in 0..<10 {
                let left = 115.4 + Double(column) * 8.88
                context.westAfricaShape(
                    ink.pale, [(left + 0.4, 82), (left + 3.6, 82), (left + 4, 108), (left, 108)])
                context.westAfricaBoxes(
                    ink.stone, [.westAfrica(left + 2.6, 82, 1.2, 26), .westAfrica(left - 0.7, 106.8, 5.4, 1.6)])
                context.westAfricaBox(ink.pale, left - 0.7, 80, 5.4, 2)
            }
            context.westAfricaShape(ink.westAfricaClayShade, [(108, 76), (157, 56), (206, 76)])
            context.westAfricaShape(ink.pale, [(114, 76), (157, 59), (200, 76)])
            context.westAfricaShape(ink.stone, [(157, 59), (200, 76), (157, 76)])
            context.westAfricaDots(ink.pale, [(157, 69, 3.4)])
            context.westAfricaDots(ink.deep, [(157, 69, 2.3)])
            context.westAfricaBox(ink.pale, 110, 75.4, 94, 4.8)
            context.westAfricaBox(ink.slope, 110, 78.6, 94, 1.6)
            for step in 0..<4 {
                let inset = Double(step) * 2.6
                context.westAfricaBox(
                    step.isMultiple(of: 2) ? ink.pale : ink.slope, 112 - inset, 108 + Double(step) * 2, 90 + inset * 2,
                    2)
            }
        }

        static let square: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaMeadow,
                [(16, 133), (36, 124), (64, 117), (100, 115.6), (150, 116.4), (226, 114), (226, 136)])
            context.westAfricaCurve(ink.leaf, [(52, 134), (90, 125), (140, 126.4), (190, 122), (226, 122), (226, 136)])
            context.westAfricaShape(ink.westAfricaSand, [(140, 116), (174, 116), (196, 129), (126, 129)])
            context.westAfricaPalm(212, base: 124, height: 50, lean: -3, ink)
            context.westAfricaFoliage(ink, [(104, 114, 5), (112, 116, 4), (206, 122, 6), (217, 121, 7)])
            context.westAfricaGrass(
                ink.westAfricaForest, [(112, 129.6, 7), (120, 130, 5), (200, 130, 7), (210, 130, 6)])
            context.ground(ink)
        }

        static let cranes: NativeCountryTravel = { context, ink, travel in
            crane(context.westAfricaLocal(5 + 45 * travel, 129, scale: 0.82), ink, travel + 0.03)
            crane(context.westAfricaLocal(25 + 43 * travel, 129), ink, travel)
        }

        private static func crane(_ bird: GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            bird.westAfricaWalk(ink.ground, hoof: ink.ground, [(10, -15, 2.3), (12.4, -15, -0.9)], width: 1.2, travel)
            bird.westAfricaCurve(
                ink.ridge, [(-2, -13), (3, -19), (9, -23), (15, -24), (18.4, -21), (16, -16.4), (9, -14)])
            bird.westAfricaCurve(ink.ground, [(-4, -9.4), (0, -15), (6, -17), (5, -13.4), (-1, -9)])
            bird.westAfricaCurve(ink.pale, [(1, -16), (6, -21), (13, -22.4), (13, -18.4), (7, -15.4)])
            bird.westAfricaCurve(ink.accent, [(-2.6, -11.4), (1, -16), (6, -18), (5.4, -14.8), (0, -11)])
            bird.westAfricaCurve(ink.westAfricaHide, [(5.4, -15), (10, -17.8), (13, -18), (11, -14.8)])
            bird.westAfricaLine(ink.slope, 2.7, [(16, -21), (19, -24.6), (18, -29), (20, -33)])
            let crown = (0..<9).map { index in 2.5 - Double(index) * 0.2 }
            var crest = Path()
            for angle in crown {
                crest.move(to: CGPoint(x: 20, y: -35))
                crest.addLine(to: CGPoint(x: 20 + cos(angle) * 6, y: -35 - sin(angle) * 6))
            }
            bird.stroke(crest, with: .color(ink.accent), style: StrokeStyle(lineWidth: 0.8, lineCap: .round))
            bird.westAfricaShape(ink.ground, [(22, -35.4), (27, -33.6), (22, -32.8)])
            bird.westAfricaOval(ink.ground, 17.8, -36.6, 5.6, 4.8)
            bird.westAfricaOval(ink.pale, 18.6, -35, 2.4, 1.6)
            bird.westAfricaOval(ink.roof, 18.8, -33.6, 2, 1.4)
            bird.westAfricaDots(ink.pale, [(21.8, -34.8, 0.5)])
        }
    }
#endif
