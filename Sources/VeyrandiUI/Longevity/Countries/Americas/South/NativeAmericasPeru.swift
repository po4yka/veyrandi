#if os(iOS)
    import SwiftUI

    enum NativePeruScene {
        static let peaks: NativeCountryDrawing = { context, ink in
            context.americasLand(
                ink.haze, [(24, 132), (52, 104), (84, 88), (112, 84), (150, 72), (184, 48), (202, 44), (224, 56)])
            context.americasLand(ink.stone, [(176, 132), (188, 66), (201, 45), (210, 47), (224, 56)])
            context.americasShape(
                ink.mid,
                [
                    (84, 114), (96, 94), (104, 84), (110, 82), (116, 88), (122, 80), (126, 62), (131, 44), (138, 28),
                    (143, 19), (149, 16), (155, 19), (160, 32), (167, 46), (171, 60), (179, 74), (188, 84), (200, 114),
                ])
            faces(&context, ink)
            context.americasCloud(ink.haze, 108, base: 48, width: 32)
            context.americasCloud(ink.haze, 160, base: 54, width: 34)
        }

        private static func faces(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            let dark: [NativeAmericasPoints] = [
                [
                    (149, 16), (155, 19), (160, 32), (167, 46), (171, 60), (179, 74), (188, 84), (196, 104), (160, 104),
                    (154, 80), (158, 60), (150, 40), (152, 26),
                ],
                [(110, 82), (116, 88), (118, 104), (108, 104), (112, 94)],
            ]
            for face in dark { context.americasShape(ink.ridge, face) }
            let lit: [NativeAmericasPoints] = [
                [(143, 19), (149, 16), (147, 30), (140, 42), (138, 30)],
                [(131, 44), (137, 36), (138, 54), (130, 64), (127, 60)],
                [(140, 58), (146, 52), (148, 70), (141, 82), (138, 74)],
                [(97, 94), (104, 84), (106, 94), (100, 104), (92, 104)],
            ]
            for face in lit { context.americasShape(ink.slope, face) }
            let green: [NativeAmericasPoints] = [
                [(126, 62), (130, 68), (136, 66), (134, 84), (138, 104), (112, 104), (122, 82)],
                [(155, 24), (159, 32), (165, 46), (162, 52), (157, 42)],
                [(168, 60), (177, 72), (188, 84), (196, 104), (178, 104), (174, 88), (166, 74)],
                [(148, 74), (154, 84), (158, 104), (140, 104), (144, 90)],
                [(143, 24), (146, 36), (143, 48), (139, 44)],
            ]
            for (index, face) in green.enumerated() {
                context.americasShape(index % 2 == 0 ? ink.americasLeafShade : ink.leaf, face)
            }
        }

        static let citadel: NativeCountryDrawing = { context, ink in
            context.americasLand(ink.leaf, [(58, 132), (84, 112), (116, 101), (160, 95), (222, 84)])
            context.americasLand(ink.americasLeafShade, [(150, 132), (166, 106), (190, 97), (222, 91)])
            for (left, base, width) in [(119.0, 104.0, 15.0), (143.0, 101.0, 16.0), (187.0, 91.0, 16.0)] {
                ruin(&context, ink, frame: CGRect(x: left, y: base - 13, width: width, height: 13))
            }
            thatched(&context, ink, left: 163, base: 97)
            thatched(&context, ink, left: 206, base: 89)
        }

        private static func ruin(_ context: inout GraphicsContext, _ ink: NativeCountryInk, frame: CGRect) {
            let left = frame.minX, top = frame.minY, width = frame.width, base = frame.maxY
            context.americasShape(
                ink.stone,
                [(left + width, top + 4), (left + width + 9, top + 5), (left + width + 9, base), (left + width, base)])
            context.americasShape(
                ink.pale,
                [
                    (left, base), (left + 0.8, top), (left + width / 2, top - 9), (left + width - 0.8, top),
                    (left + width, base),
                ])
            for (offset, drop) in [(0.24, 0.3), (0.6, 0.3)] {
                let place = left + width * offset, start = top + frame.height * drop - 2.6
                context.americasShape(
                    ink.deep,
                    [(place + 0.5, start), (place + 2.4, start), (place + 2.9, start + 5), (place, start + 5)])
            }
            for (offset, drop, size) in [
                (0.1, 0.62, 3.0), (0.44, 0.74, 3.4), (0.74, 0.58, 2.8), (0.42, -0.22, 2.6), (0.2, 0.9, 3.0),
            ] {
                context.americasBox(ink.slope, left + width * offset, top + frame.height * drop, size, 1)
            }
            for drop in [4.0, 8.0] { context.americasBox(ink.slope, left + width + 2 + drop * 0.4, base - drop, 3, 1) }
        }

        private static func thatched(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, left: Double, base: Double
        ) {
            context.americasBox(ink.stone, left, base - 9, 21, 9)
            context.americasBox(ink.pale, left, base - 9, 13, 9)
            context.americasShape(
                ink.deep, [(left + 4.4, base - 7), (left + 7.6, base - 7), (left + 8.2, base), (left + 3.8, base)])
            for (offset, drop) in [(1.0, 5.0), (9.6, 3.0), (10.0, 6.4)] {
                context.americasBox(ink.slope, left + offset, base - drop, 2.4, 1)
            }
            context.americasShape(
                ink.americasWood.mix(with: ink.pale, by: 0.3),
                [(left - 2.4, base - 7.6), (left + 3, base - 19), (left + 17, base - 19), (left + 23, base - 7.6)])
            context.americasShape(
                ink.americasWood,
                [(left + 13, base - 7.6), (left + 14.4, base - 19), (left + 17, base - 19), (left + 23, base - 7.6)])
            for (offset, drop) in [(2.0, 11.0), (7.6, 14.0), (9.0, 10.0)] {
                context.americasLine(
                    ink.americasWood, 0.8, [(left + offset, base - drop), (left + offset - 0.8, base - drop + 2.6)])
            }
        }

        static let terraces: NativeCountryDrawing = { context, ink in
            for (index, start) in [(0, 96.0), (1, 84.0), (2, 70.0), (3, 54.0)] {
                let top = 103 + Double(index) * 6.6
                context.americasLand(
                    ink.stone,
                    [(start - 12, top + 9), (start, top + 2), (start + 30, top), (222, top - 6 + Double(index) * 1.4)],
                    floor: top + 9)
                context.americasLand(
                    ink.leaf,
                    [
                        (start - 14, top + 9), (start, top + 5), (start + 30, top + 4),
                        (222, top - 1.6 + Double(index) * 1.4),
                    ])
                for place in stride(from: start + 12 + Double(index % 2) * 5, to: 218, by: 13) {
                    let rise = (place - start) / (222 - start) * 5
                    context.americasBox(ink.slope, place, top + 2.2 - rise, 4.6, 1)
                }
            }
            for step in 0..<7 {
                context.americasBox(ink.pale, 186 - Double(step) * 2, 100 + Double(step) * 4, 9, 2.4)
                context.americasBox(ink.slope, 186 - Double(step) * 2, 102.4 + Double(step) * 4, 9, 1.2)
            }
            context.americasGrass(ink.americasLeafShade, [(112, 129, 5), (146, 128, 4), (208, 128, 6)])
            context.ground(ink)
        }

        static let llama: NativeCountryTravel = { context, ink, travel in
            let distance = 44 * travel
            let local = context.americasPlaced(CGPoint(x: 18 + distance, y: 129), scale: 1.06)
            let coat = ink.americasWood.mix(with: ink.pale, by: 0.42), shade = ink.americasWood
            let hips = [(7.6, 0.0, -1.2), (27.6, 0.5, 1.0), (10.4, 0.5, -1.2), (25.0, 0.0, 1.0)]
            for (index, leg) in hips.enumerated() {
                let far = index < 2
                if index == 2 { body(local, ink, coat, shade) }
                let phase = leg.1 + 0.25 * Double(index % 2)
                let step = NativeAmericasGait.step(distance, stride: 4, phase: phase, lift: 2)
                local.americasLeg(
                    (far ? shade : coat, ink.deep), hip: CGPoint(x: leg.0, y: -16), step: step, bend: leg.2,
                    width: far ? 2.8 : 3.2)
            }
        }

        private static func body(_ context: GraphicsContext, _ ink: NativeCountryInk, _ coat: Color, _ shade: Color) {
            context.americasBlob(shade, [(4, -27), (0.6, -31), (-3.4, -29.6), (-3.6, -24), (-1, -20.6), (3, -22)])
            context.americasBlob(shade, [(29.6, -51), (27.6, -56), (29, -60.6), (31.6, -57), (32, -52)])
            context.americasBlob(
                coat,
                [
                    (1.6, -24), (5, -28.8), (13, -28), (21, -28.6), (25.4, -32), (27.2, -40), (28, -49), (31, -51.8),
                    (34, -49), (33.8, -42), (33.2, -33), (32.8, -24), (29, -17), (20, -14), (10, -14), (3.4, -16),
                ])
            context.americasBlob(
                coat,
                [
                    (28.4, -49), (30.6, -53.4), (34.4, -53.6), (38, -51), (41.8, -49.2), (41.6, -46.8), (37, -46),
                    (32.6, -45.4),
                ])
            for left in [3.0, 9.0, 15.0, 21.0] { context.americasOval(shade, left, -18.4, 8, 5) }
            context.americasBlob(coat, [(3, -23), (12, -25), (26, -24), (31, -20), (24, -16), (12, -16), (4, -17.4)])
            context.americasBlob(
                coat.mix(with: shade, by: 0.35),
                [(25.6, -32), (27.4, -41), (28.4, -48.6), (29.8, -48), (29.6, -40), (28.6, -31), (26, -27)])
            context.americasBlob(ink.pale, [(38.4, -50.4), (42, -49.2), (41.8, -46.8), (38, -46.2)])
            context.americasBlob(coat, [(31.8, -52), (30.8, -57.6), (32.6, -62), (35, -58), (34.8, -52.6)])
            context.americasBlob(ink.roof, [(32.6, -53), (32, -57.4), (32.8, -59.6), (34, -57.4), (33.8, -53)])
            context.disc(CGPoint(x: 36.4, y: -50), 1, ink.deep)
            context.americasLine(ink.deep, 0.8, [(41.4, -47.6), (38.8, -47.4)])
            blanket(context, ink)
        }

        private static func blanket(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.americasShape(ink.roof, [(9.6, -29), (21, -29.2), (22.4, -17.4), (8.6, -17.4)])
            for (top, color) in [(-26.8, ink.accent), (-23.6, ink.pale), (-20.4, ink.leaf)] {
                context.americasBox(color, 9.2, top, 12.6, 1.5)
            }
            for left in [9.0, 12.2, 15.4, 18.6, 21.0] { context.americasBox(ink.accent, left, -17.4, 1.2, 2.4) }
            context.americasShape(ink.roof, [(26.6, -37), (34, -36), (33.8, -33.4), (25.8, -34.4)])
            for (left, top) in [(27.6, -33.6), (30.4, -33.2), (33.0, -33.0)] {
                context.disc(CGPoint(x: left, y: top), 1.2, ink.accent)
            }
        }
    }
#endif
