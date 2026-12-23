#if os(iOS)
    import SwiftUI

    enum NativeCapeVerdeScene {
        static let volcano: NativeCountryDrawing = { context, ink in
            context.westAfricaShape(
                ink.slope,
                [
                    (54, 116), (66, 102), (76, 92), (84, 78), (92, 74), (98, 64), (108, 62), (114, 58), (124, 64),
                    (132, 62), (142, 78), (160, 116),
                ])
            context.westAfricaShape(
                ink.stone,
                [(84, 78), (92, 74), (98, 64), (108, 62), (114, 58), (112, 72), (104, 80), (98, 92), (90, 88)])
            let cone: [(Double, Double)] = [
                (100, 118), (122, 96), (138, 72), (149, 46), (157, 24), (161, 14), (166, 17), (172, 18), (177, 14),
                (183, 26), (193, 48), (206, 72), (224, 94), (224, 118),
            ]
            context.westAfricaShape(ink.mid, cone)
            context.westAfricaShape(
                ink.ridge,
                [
                    (172, 18), (177, 14), (183, 26), (193, 48), (206, 72), (224, 94), (224, 118), (182, 118), (178, 88),
                    (182, 62), (174, 42),
                ])
            context.westAfricaCurve(
                ink.deep, [(160, 44), (164, 48), (161, 68), (166, 88), (178, 112), (150, 114), (152, 92), (156, 66)])
            context.westAfricaShape(
                ink.slope, [(161, 14), (166, 17), (172, 18), (169, 22), (164, 21), (159, 27), (157, 24)])
        }

        static let town: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.ridge, [(74, 134), (88, 112), (110, 106), (150, 104), (200, 102), (234, 100), (234, 136)])
            for (index, house) in [(110.0, 88.0, 21.0), (133.0, 82.0, 24.0), (159.0, 87.0, 20.0), (181.0, 80.0, 20.0)]
                .enumerated()
            {
                sobrado(
                    context, ink, CGRect(x: house.0, y: house.1, width: house.2, height: 112 - house.1), tone: index % 3
                )
            }
        }

        private static func sobrado(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect, tone: Int
        ) {
            let front = [ink.pale, ink.westAfricaClay, ink.haze][tone]
            context.fill(Path(frame), with: .color(front))
            context.hip(frame, height: 6, ink.roof)
            context.windows(
                CGRect(x: frame.minX + 1, y: frame.minY + 3, width: frame.width - 2, height: 9), columns: 3, rows: 1,
                ink.deep)
            context.westAfricaBox(ink.deep, frame.minX - 1, frame.minY + 11.4, frame.width + 2, 1.4)
            for post in 0...5 {
                context.westAfricaBox(
                    ink.deep, frame.minX - 0.6 + Double(post) * (frame.width + 0.4) / 5, frame.minY + 8.4, 0.8, 3)
            }
            context.arches(
                CGRect(x: frame.minX + 1, y: frame.minY + 15, width: frame.width - 2, height: frame.height - 15),
                count: 3,
                ink.ridge)
        }

        static let sea: NativeCountryDrawing = { context, ink in
            context.westAfricaLine(ink.stone, 4.4, [(209, 116), (208, 98)])
            for tip in [(196.0, 82.0), (204.0, 78.0), (213.0, 78.0), (220.0, 83.0)] {
                context.westAfricaLine(ink.stone, 2.2, [(208, 100), ((208 + tip.0) / 2 + 0.6, 90), tip])
            }
            for (left, top, width) in [(188.0, 73.0, 18.0), (197.0, 68.0, 20.0), (209.0, 71.0, 20.0)] {
                context.westAfricaOval(ink.leaf, left, top, width, 11)
            }
            context.water(top: 111, from: 32, ink)
            for (left, width, height) in [(180.0, 22.0, 9.0), (196.0, 28.0, 14.0), (168.0, 12.0, 5.0)] {
                context.westAfricaShape(
                    ink.deep,
                    [
                        (left, 130), (left + width * 0.2, 130 - height * 0.8), (left + width * 0.5, 130 - height),
                        (left + width * 0.84, 130 - height * 0.5), (left + width, 130),
                    ])
            }
            context.ground(ink)
        }

        static func turtle(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let local = context.westAfricaLocal(44 + 76 * travel, 121 + 1.2 * sin(travel * 10 * .pi))
            let stroke = 4 * sin(travel * 10 * .pi + 0.7)
            local.westAfricaCurve(ink.westAfricaThatchShade, [(20, 1), (24, 1), (17 - stroke, 7), (12 - stroke, 7.4)])
            local.westAfricaCurve(
                ink.westAfricaThatchShade, [(4, 1), (7, 2), (1 + stroke * 0.5, 6), (-3 + stroke * 0.5, 5)])
            local.westAfricaCurve(ink.pale, [(1, 1), (14, 3.6), (26, 1.4), (14, -1)])
            local.westAfricaCurve(ink.accent, [(24, -1), (28, -4.4), (33, -4), (35, -1.4), (32, 0.8), (26, 1.6)])
            local.westAfricaCurve(ink.roof, [(-2, 1), (3, -5), (12, -8.6), (21, -6), (26, 0), (22, 1.8), (8, 1.8)])
            for (left, top) in [(5.0, -4.6), (11.0, -6.6), (17.0, -5.0)] {
                local.westAfricaShape(
                    ink.accent, [(left, top + 4.4), (left + 1.2, top), (left + 4, top + 0.2), (left + 5, top + 4.4)])
            }
            local.disc(CGPoint(x: 31, y: -2.4), 0.8, ink.deep)
        }
    }
#endif
