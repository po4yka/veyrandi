#if os(iOS)
    import SwiftUI

    enum NativeTogoScene {
        static let hills: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.slope,
                [
                    (36, 136), (60, 110), (78, 92), (92, 78), (104, 70), (118, 74), (132, 66), (148, 56), (166, 60),
                    (186, 52), (206, 54), (226, 46), (226, 130),
                ])
            context.westAfricaCurve(
                ink.stone, [(92, 78), (104, 70), (118, 74), (112, 88), (98, 104), (84, 112), (76, 104), (84, 90)])
            context.westAfricaCurve(
                ink.westAfricaMeadow, [(42, 135), (72, 114), (104, 106), (160, 100), (226, 98), (226, 131)])
            context.westAfricaFoliage(ink, [(70, 114, 5), (80, 110, 6), (90, 106, 6), (100, 104, 5)])
            context.westAfricaCurve(
                ink.mid,
                [
                    (188, 124), (192, 104), (190, 82), (190, 62), (194, 48), (190, 34), (186, 26), (190, 26), (197, 40),
                    (203, 46), (209, 38), (214, 24), (218, 24), (215, 44), (222, 60), (226, 90), (226, 124),
                ])
            context.westAfricaCurve(
                ink.ridge, [(206, 124), (209, 92), (206, 66), (211, 50), (222, 60), (226, 90), (226, 124)])
            context.westAfricaLine(ink.mid, 2, [(193, 44), (182, 38), (174, 28)])
            context.westAfricaFoliage(
                ink,
                [(172, 24, 7), (184, 18, 8), (197, 24, 6), (214, 16, 8), (223, 24, 7), (180, 34, 5), (204, 34, 5)])
        }

        static let takienta: NativeCountryDrawing = { context, ink in
            tower(context, ink, CGRect(x: 137, y: 58, width: 22, height: 22))
            hat(context, ink, CGRect(x: 131, y: 38, width: 34, height: 24))
            context.westAfricaCurve(
                ink.westAfricaClayShade,
                [
                    (112, 132), (113, 100), (115, 77), (122, 73), (132, 75), (140, 71), (150, 69), (160, 71), (168, 75),
                    (178, 73), (184, 78), (186, 104), (187, 132),
                ])
            context.westAfricaCurve(
                ink.roof,
                [
                    (112, 132), (113, 100), (115, 77), (122, 73), (132, 75), (140, 71), (150, 69), (159, 71), (163, 92),
                    (164, 132),
                ])
            for knob in [128.0, 140, 150, 160, 172] {
                context.westAfricaCurve(ink.roof, [(knob - 2, 76), (knob, 66), (knob + 2, 76)])
            }
            for ring in 0..<7 {
                let top = 81 + Double(ring) * 7
                context.westAfricaLine(ink.westAfricaClay, 0.8, [(114.6, top), (138, top + 1.4), (162, top + 0.4)])
                context.westAfricaLine(ink.roof, 0.8, [(164.6, top + 0.4), (176, top + 1), (185, top)])
            }
            context.westAfricaBoxes(
                ink.westAfricaThatchShade, (0..<6).map { .westAfrica(126 + Double($0) * 8.6, 77.4, 2.2, 1.8) })
            tower(context, ink, CGRect(x: 100, y: 76, width: 25, height: 54))
            hat(context, ink, CGRect(x: 93, y: 54, width: 39, height: 27))
            tower(context, ink, CGRect(x: 175, y: 72, width: 27, height: 58))
            hat(context, ink, CGRect(x: 168, y: 47, width: 41, height: 30))
            context.westAfricaCurve(ink.westAfricaClay, [(139, 132), (140, 104), (150, 99), (160, 104), (161, 132)])
            context.westAfricaCurve(ink.ground, [(143, 134), (143.6, 108), (150, 103.4), (156.4, 108), (157, 134)])
            context.westAfricaCurve(
                ink.westAfricaThatchShade, [(133, 104), (138, 96), (150, 90), (162, 96), (167, 104), (150, 107)])
            context.westAfricaCurve(
                ink.westAfricaThatch, [(133, 103), (138, 95.4), (150, 90), (154, 96), (152, 104.6), (142, 105)])
            ladder(context, ink)
        }

        private static func tower(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect) {
            let left = frame.minX, right = frame.maxX, top = frame.minY, base = frame.maxY, height = frame.height
            context.westAfricaCurve(
                ink.westAfricaClayShade,
                [
                    (left + 2, top), (right - 2, top), (right, top + height * 0.4), (right + 1, base),
                    (left - 1, base), (left, top + height * 0.4),
                ])
            context.westAfricaCurve(
                ink.roof,
                [
                    (left + 2, top), (left + frame.width * 0.66, top), (left + frame.width * 0.7, top + height * 0.5),
                    (left + frame.width * 0.66, base), (left - 1, base), (left, top + height * 0.4),
                ])
            if height > 30 {
                context.westAfricaCurve(
                    ink.westAfricaClay,
                    [
                        (left + 3, top + 3), (left + 6, top + 3), (left + 7, top + height * 0.5), (left + 5, base - 2),
                        (left + 1, base - 2), (left + 1.6, top + height * 0.45),
                    ])
            }
            for ring in 1..<max(2, Int(height / 7.4)) {
                let line = top + Double(ring) * 7.4
                context.westAfricaLine(
                    ink.westAfricaClay, 0.8,
                    [(left + 1, line), (left + frame.width * 0.36, line + 1.4), (left + frame.width * 0.68, line)])
            }
        }

        private static func hat(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect) {
            let middle = frame.midX, half = frame.width / 2, low = frame.maxY, high = frame.minY
            var straw = Path(), shade = Path()
            for index in 0..<10 {
                let left = frame.minX + Double(index) * frame.width / 10, tail = index.isMultiple(of: 2) ? 2.4 : 0.8
                let blade = [
                    (left, low - 3), (left + frame.width / 10, low - 3), (left + frame.width / 14, low + tail),
                    (left + 0.6, low + tail),
                ]
                if index < 6 { straw.addPath(.polygon(blade)) } else { shade.addPath(.polygon(blade)) }
            }
            context.fill(straw, with: .color(ink.westAfricaThatch))
            context.fill(shade, with: .color(ink.westAfricaThatchShade))
            context.westAfricaCurve(
                ink.westAfricaThatchShade,
                [
                    (frame.minX, low - 2), (middle - half * 0.62, low - frame.height * 0.5), (middle - 2, high + 2),
                    (middle + 2, high + 2), (middle + half * 0.62, low - frame.height * 0.5), (frame.maxX, low - 2),
                    (middle, low),
                ])
            context.westAfricaCurve(
                ink.westAfricaThatch,
                [
                    (frame.minX, low - 2), (middle - half * 0.62, low - frame.height * 0.5), (middle - 2, high + 2),
                    (middle + 0.6, high + 2), (middle + half * 0.2, low - frame.height * 0.5),
                    (middle + half * 0.24, low - 0.6),
                    (middle - half * 0.4, low - 0.4),
                ])
            for (reach, drop) in [(0.36, 0.42), (0.6, 0.66)] {
                context.westAfricaLine(
                    ink.westAfricaThatchShade, 0.9,
                    [
                        (middle - half * reach, high + frame.height * drop),
                        (middle - half * 0.1, high + frame.height * (drop + 0.07)),
                        (middle + half * reach * 0.36, high + frame.height * (drop + 0.03)),
                    ])
            }
            context.westAfricaBox(ink.westAfricaThatchShade, middle - 1, high - 2, 2, 5)
        }

        private static func ladder(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westAfricaLine(ink.westAfricaThatch, 2.6, [(172.6, 128), (165.4, 76)])
            context.westAfricaLine(ink.westAfricaThatch, 1.6, [(166, 80), (162.6, 72)])
            context.westAfricaBoxes(
                ink.westAfricaThatchShade,
                (0..<7).map { .westAfrica(165.2 + Double($0) * 0.96, 82 + Double($0) * 6.6, 3.4, 1.4) })
        }

        static let yard: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaSandShade, [(34, 133), (60, 126), (110, 124.6), (170, 125.4), (226, 123), (226, 136)])
            for (center, height) in [(128.0, 13.0), (134.6, 8), (208, 11)] {
                context.westAfricaCurve(
                    ink.westAfricaClayShade,
                    [
                        (center - 4, 130), (center - 2.6, 129 - height * 0.6), (center, 129 - height),
                        (center + 2.6, 129 - height * 0.6), (center + 4, 130),
                    ])
                context.westAfricaCurve(
                    ink.westAfricaClay,
                    [
                        (center - 3.6, 130), (center - 2.2, 129 - height * 0.6), (center - 0.4, 130 - height),
                        (center, 129 - height * 0.5), (center - 0.6, 130),
                    ])
            }
            context.westAfricaGrass(ink.leaf, [(92, 129.6, 7), (99, 130, 5), (214, 130, 7)])
            context.ground(ink)
        }

        static let guineaFowl: NativeCountryTravel = { context, ink, travel in
            for (left, size, shift) in [(6.0, 0.8, 0.02), (24, 0.92, 0.05), (45, 1.06, 0.0)] {
                fowl(context.westAfricaLocal(left + 54 * travel, 129, scale: size), ink, travel + shift)
            }
        }

        private static func fowl(_ bird: GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            bird.westAfricaWalk(
                ink.accent, hoof: ink.westAfricaThatchShade, [(9, -6, 2.3), (11.4, -6, -0.9)], width: 1.4, travel)
            bird.westAfricaCurve(
                ink.deep,
                [
                    (-1.4, -4.6), (0.6, -9), (5, -13.4), (11, -14.6), (15.4, -13.6), (17.6, -16.6), (19, -20),
                    (20.8, -19.4),
                    (20.4, -14.6), (18, -8.4), (13, -5), (6, -4.4),
                ])
            bird.westAfricaCurve(ink.ridge, [(0, -6), (4, -11), (10, -12.6), (13, -10), (9, -6.4), (3, -5.2)])
            bird.westAfricaDots(
                ink.pale,
                [
                    (3.4, -8.4, 0.7), (6, -10.8, 0.7), (6, -7, 0.7), (8.8, -8.8, 0.7), (9.4, -11.8, 0.7),
                    (11.6, -7, 0.7),
                    (12, -9.8, 0.7), (13, -12.6, 0.7), (14.6, -8.4, 0.7), (15.4, -11.2, 0.7), (1.6, -5.8, 0.6),
                    (17, -13, 0.6),
                ])
            bird.westAfricaCurve(ink.haze, [(18, -18), (19.2, -21.4), (21.6, -21.4), (22.8, -19.4), (21, -17.2)])
            bird.westAfricaShape(ink.roof, [(18.6, -20.8), (19, -24), (21.4, -21.2)])
            bird.westAfricaShape(ink.accent, [(22.2, -20.6), (25.2, -18.6), (22, -18.2)])
            bird.westAfricaOval(ink.roof, 21.2, -18.2, 1.8, 2.8)
            bird.westAfricaDots(ink.ground, [(21.2, -19.8, 0.5)])
        }
    }
#endif
