#if os(iOS)
    import SwiftUI

    enum NativeGuineaScene {
        static let plateau: NativeCountryDrawing = { context, ink in
            context.westAfricaShape(
                ink.stone,
                [
                    (54, 132), (72, 108), (80, 100), (82, 78), (88, 74), (90, 52), (96, 46), (98, 34), (220, 26),
                    (220, 132),
                ])
            context.westAfricaShape(
                ink.pale, [(98, 34), (96, 46), (90, 52), (88, 74), (104, 74), (106, 50), (110, 33.4)])
            for points in [
                [(150.0, 31.0), (146.0, 60.0), (150.0, 100.0), (168.0, 100.0), (162.0, 58.0), (166.0, 30.0)],
                [(186.0, 28.0), (182.0, 56.0), (188.0, 100.0), (220.0, 100.0), (220.0, 26.0)],
            ] {
                context.westAfricaShape(ink.slope, points)
            }
            for (left, top, width) in [
                (92.0, 48.0, 27.0), (130.0, 45.0, 40.0), (176.0, 42.0, 44.0), (88.0, 62.0, 31.0), (130.0, 60.0, 26.0),
                (164.0, 58.0, 56.0), (84.0, 77.0, 35.0), (130.0, 76.0, 48.0), (190.0, 73.0, 30.0),
            ] {
                context.westAfricaShape(
                    ink.mid,
                    [
                        (left, top), (left + width, top - width * 0.05), (left + width - 3, top + 2.6),
                        (left + 2, top + 2.4),
                    ])
            }
            context.westAfricaShape(
                ink.westAfricaMeadow, [(97, 35), (108, 30), (160, 26), (220, 21), (220, 28), (160, 32), (110, 36)])
            for (left, top, width) in [
                (134.0, 21.0, 14.0), (146.0, 18.0, 16.0), (186.0, 14.0, 18.0), (202.0, 12.0, 18.0),
            ] {
                context.westAfricaOval(ink.leaf, left, top, width, width * 0.8)
            }
            context.westAfricaShape(ink.ridge, [(117, 36), (132, 35), (134, 104), (115, 104)])
            context.westAfricaShape(ink.pale, [(120, 33), (128, 32.6), (130.4, 104), (118, 104)])
            context.westAfricaShape(ink.stone, [(123, 40), (124.2, 40), (125, 98), (122.6, 98)])
        }

        static let valley: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaMeadow, [(40, 140), (72, 112), (104, 104), (140, 106), (180, 98), (236, 92), (236, 142)])
            for (left, top, width) in [(108.0, 98.0, 20.0), (122.0, 100.0, 22.0)] {
                context.westAfricaOval(ink.haze, left, top, width, 11)
            }
            for (left, top, width) in [
                (74.0, 101.0, 16.0), (86.0, 97.0, 18.0), (142.0, 94.0, 20.0), (196.0, 86.0, 22.0), (208.0, 82.0, 24.0),
            ] {
                context.westAfricaOval(ink.westAfricaForest, left, top, width, width * 0.9)
            }
        }

        static let houses: NativeCountryDrawing = { context, ink in
            house(context, ink, (199, 127, 40))
            house(context, ink, (158, 129, 54))
            for post in 0..<9 {
                let left = 106 + Double(post) * 3
                context.westAfricaLine(ink.westAfricaThatchShade, 1.3, [(left, 129), (left + 1, 119)])
            }
            context.westAfricaLine(ink.westAfricaThatch, 1.2, [(105, 122), (132, 122)])
            context.ground(ink)
        }

        private static func house(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ place: (Double, Double, Double)
        ) {
            let (center, base, width) = place
            context.wall(CGRect(x: center - width * 0.4, y: base - 13, width: width * 0.8, height: 13), ink)
            context.westAfricaBox(ink.deep, center - width * 0.09, base - 12, width * 0.18, 12)
            for (index, part) in [1.0, 0.8, 0.58, 0.34].enumerated() {
                let low = base - 8 - Double(index) * width * 0.15, half = width * 0.5 * part
                let high = low - width * 0.22
                context.westAfricaShape(
                    ink.westAfricaThatch,
                    [
                        (center - half, low), (center - half * 0.7, high), (center + half * 0.7, high),
                        (center + half, low),
                    ])
                context.westAfricaShape(
                    ink.westAfricaThatchShade,
                    [
                        (center + half * 0.3, high), (center + half * 0.7, high), (center + half, low),
                        (center + half * 0.4, low),
                    ])
                context.westAfricaShape(
                    ink.westAfricaThatchShade,
                    [
                        (center - half, low), (center + half, low), (center + half * 0.94, low + 1.6),
                        (center - half * 0.94, low + 1.6),
                    ])
            }
            context.westAfricaShape(
                ink.westAfricaThatchShade,
                [
                    (center - width * 0.1, base - 8 - width * 0.66), (center, base - 10 - width * 0.84),
                    (center + width * 0.1, base - 8 - width * 0.66),
                ])
        }

        static func taxi(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let local = context.westAfricaLocal(24 + 58 * travel, 129 + 0.5 * sin(travel * 20 * .pi))
            for (tint, frame) in [
                (ink.roof, CGRect(x: 5, y: -26, width: 10, height: 10)),
                (ink.leaf, CGRect(x: 14, y: -28, width: 9, height: 12)),
                (ink.stone, CGRect(x: 21, y: -24, width: 8, height: 8)),
            ] {
                local.westAfricaShape(
                    tint,
                    [
                        (frame.minX, frame.maxY), (frame.minX, frame.minY + 2), (frame.minX + 1.6, frame.minY),
                        (frame.maxX - 1.6, frame.minY), (frame.maxX, frame.minY + 2), (frame.maxX, frame.maxY),
                    ])
            }
            local.westAfricaBox(ink.deep, 3, -17, 28, 1.4)
            local.westAfricaShape(
                ink.accent,
                [(0, -3), (0, -9.6), (2.6, -15.8), (24, -15.8), (30.4, -10), (39, -8.6), (40.4, -3)])
            local.westAfricaShape(ink.deep, [(3, -10), (4.6, -14.4), (11, -14.4), (11, -10)])
            local.westAfricaShape(ink.deep, [(12.6, -10), (12.6, -14.4), (19, -14.4), (19, -10)])
            local.westAfricaShape(ink.deep, [(20.6, -10), (20.6, -14.4), (23.6, -14.4), (28.4, -10)])
            local.westAfricaBox(ink.pale, 37, -7.4, 2.8, 1.8)
            for wheel in [8.0, 31.4] {
                local.disc(CGPoint(x: wheel, y: -3), 3.6, ink.deep)
                local.disc(CGPoint(x: wheel, y: -3), 1.5, ink.stone)
            }
        }
    }

    enum NativeGuineaBissauScene {
        static let island: NativeCountryDrawing = { context, ink in
            context.cloud(92, 44, width: 38, ink)
            context.westAfricaShape(ink.mid, [(28, 132), (48, 106), (220, 106), (220, 132)])
            context.westAfricaCurve(ink.slope, [(62, 110), (78, 99), (104, 96), (128, 100), (140, 110)])
            for (center, height, lean) in [
                (152.0, 74.0, -6.0), (172.0, 92.0, 4.0), (194.0, 78.0, 6.0), (212.0, 98.0, -4.0),
            ] {
                context.palm(center, base: 112, height: height * 0.92, lean: lean, ink)
            }
            for (left, top, width) in [
                (122.0, 88.0, 24.0), (138.0, 80.0, 26.0), (158.0, 76.0, 28.0), (180.0, 72.0, 28.0), (198.0, 66.0, 34.0),
            ] {
                context.westAfricaOval(ink.westAfricaForest, left, top, width, 44)
            }
        }

        static let hut: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(ink.haze, [(116, 126), (132, 113), (160, 109), (200, 107), (236, 107), (236, 130)])
            let frame = CGRect(x: 150, y: 92, width: 40, height: 20)
            context.wall(frame, ink)
            context.westAfricaTeeth(ink.roof, CGRect(x: 150, y: 105, width: 40, height: 6), count: 8)
            context.westAfricaBox(ink.deep, 165, 96, 9, 16)
            for post in [144.0, 156.0, 183.0, 195.0] { context.westAfricaBox(ink.deep, post, 90, 1.5, 22) }
            context.westAfricaShape(ink.westAfricaThatch, [(137, 95), (164, 62), (176, 62), (203, 95), (170, 97)])
            context.westAfricaShape(ink.westAfricaThatchShade, [(172, 62), (176, 62), (203, 95), (182, 96.4)])
            context.westAfricaShape(ink.westAfricaThatchShade, [(161, 65), (165, 58), (175, 58), (179, 65)])
        }

        static let mangroves: NativeCountryDrawing = { context, ink in
            context.westAfricaShape(ink.mid, [(28, 132), (38, 119), (220, 117), (220, 132)])
            for (left, top, width) in [(60.0, 125.0, 14.0), (150.0, 122.0, 16.0), (172.0, 126.0, 12.0)] {
                context.westAfricaBox(ink.pale, left, top, width, 0.9)
            }
            for (center, crown, reach) in [(126.0, 92.0, 14.0), (214.0, 95.0, 15.0)] {
                for side in [-1.0, -0.62, -0.28, 0.3, 0.64, 1.0] {
                    context.westAfricaLine(
                        ink.deep, 1.5,
                        [(center, crown + 9), (center + side * reach * 0.7, crown + 14), (center + side * reach, 126)])
                }
                context.westAfricaLine(ink.deep, 2.4, [(center, crown + 12), (center, crown)])
                for (across, down, share) in [(-1.24, -2.0, 1.2), (-0.1, -1.0, 1.3), (-0.72, -11.0, 1.4)] {
                    context.westAfricaOval(ink.leaf, center + across * reach, crown + down, share * reach, reach * 0.9)
                }
            }
            context.ground(ink)
        }

        static func dolphin(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let wave = sin(travel * 2.5 * .pi), height = abs(wave)
            var air = context
            air.clip(to: .box(0, 0, 220, 121))
            let left = 52 + 32 * travel
            var local = air.westAfricaLocal(left, 121 - 24 * height)
            local.rotate(by: .degrees(-34 * cos(travel * 2.5 * .pi) * (wave < 0 ? -1 : 1)))
            local.westAfricaCurve(ink.ridge, [(-2, -5), (-6, -11), (1, -8), (5, -4)])
            local.westAfricaCurve(ink.ridge, [(-15, 3), (-23, 3), (-25.6, 7.4), (-20, 6.4), (-20, 11), (-15, 6)])
            local.westAfricaCurve(
                ink.ridge,
                [
                    (-17, 4), (-10, -3), (0, -6.4), (9, -5.6), (14, -1.6), (19.4, 0), (19, 2), (13, 2.6), (4, 3.4),
                    (-8, 3),
                ])
            local.westAfricaCurve(ink.pale, [(18.8, 1.4), (12, 0.6), (4, 1.4), (-6, 2.4), (4, 3.6), (13, 3)])
            local.westAfricaCurve(ink.deep, [(5, 1.4), (2, 7.6), (0, 7.4), (1, 1.6)])
            local.disc(CGPoint(x: 11.6, y: -1.8), 0.7, ink.pale)
            for (shift, size) in [(-14.0, 7.0), (-6.0, 9.0), (3.0, 7.0)] {
                context.westAfricaOval(ink.pale, left + shift, 120.4 - size * 0.12, size, 2.4)
            }
        }
    }
#endif
