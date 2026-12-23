#if os(iOS)
    import SwiftUI

    enum NativeSloveniaScene {
        static let alps: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.shape(
                ink.slope,
                [
                    (44, 132), (62, 88), (80, 66), (90, 70), (110, 36), (118, 38), (132, 22), (138, 24), (146, 11),
                    (156, 24), (164, 22), (178, 44), (190, 38), (220, 66), (220, 132),
                ])
            brush.shape(
                ink.mid,
                [
                    (146, 11), (156, 24), (164, 22), (178, 44), (190, 38), (220, 66), (220, 110), (150, 110), (158, 70),
                    (146, 48), (150, 30),
                ])
            brush.shape(
                ink.pale,
                [
                    (104, 46), (110, 36), (118, 38), (132, 22), (138, 24), (146, 11), (156, 24), (164, 22), (173, 36),
                    (164, 34), (160, 42), (152, 32), (147, 46), (138, 34), (130, 44), (122, 42), (114, 52),
                ])
            brush.shape(
                ink.pale.mix(with: ink.mid, by: 0.25),
                [(146, 11), (156, 24), (164, 22), (173, 36), (164, 34), (160, 42), (152, 32), (147, 46), (150, 30)])
            brush.land(ink.ridge, [(30, 131), (56, 100), (90, 86), (124, 90), (160, 84), (220, 72)])
            for index in 0..<9 {
                context.conifer(
                    54 + Double(index) * 13, base: 106 - Double(index), height: 20 + Double(index % 3) * 5, ink)
            }
        }

        static let castle: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.shape(
                ink.stone,
                [(166, 112), (174, 92), (180, 76), (186, 58), (196, 54), (220, 52), (220, 112)])
            brush.shape(ink.mid, [(196, 54), (220, 52), (220, 112), (196, 112), (204, 90), (194, 74)])
            brush.block(ink.pale, 187, 40, 33, 16)
            brush.shape(ink.roof, [(203, 41), (207, 31), (220, 31), (220, 41)])
            brush.block(ink.pale, 190, 32, 11, 24)
            brush.cone(ink.roof, 195.5, 33, 15, 13)
            for left in [193.0, 206.0, 212.0] { brush.box(ink.deep, left, 44, 2.2, 4.4) }
            for (center, base, height) in [(172.0, 112.0, 24.0), (181.0, 112.0, 34.0), (192.0, 112.0, 26.0)] {
                context.conifer(center, base: base, height: height, ink)
            }
            for (center, height) in [(204.0, 26.0), (215.0, 32.0)] {
                context.tree(center, base: 112, height: height, ink)
            }
        }

        static let island: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            context.water(top: 106, from: 18, ink)
            for (center, height) in [(97.0, 20.0), (105.0, 30.0), (150.0, 32.0), (158.0, 24.0), (165.0, 17.0)] {
                context.tree(center, base: 109, height: height, ink)
            }
            brush.block(ink.pale, 111, 64, 12, 44)
            brush.shape(ink.ridge, [(109, 65), (113, 58), (121, 58), (125, 65)])
            brush.block(ink.pale, 114, 53, 6, 6)
            brush.cone(ink.ridge, 117, 54, 9, 16)
            brush.box(ink.deep, 115, 69, 3.4, 6)
            context.wall(CGRect(x: 124, y: 88, width: 26, height: 20), ink)
            brush.shape(ink.roof, [(122, 89), (127, 77), (146, 77), (152, 89)])
            context.arches(CGRect(x: 125, y: 92, width: 20, height: 9), count: 3, ink.deep)
            brush.blob(
                ink.ridge,
                [(88, 113), (92, 106), (108, 105), (130, 104), (156, 105), (172, 107), (176, 113), (130, 114)])
            brush.shape(ink.stone, [(131, 105), (139, 105), (142, 113), (128, 113)])
            for step in 0..<3 { brush.box(ink.pale, 129.6, 106.4 + Double(step) * 2.4, 10.6, 0.9) }
            context.ground(ink)
        }

        static func pletna(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let brush = NativeEasternEuropeBrush(context, ink).moved(30 + 62 * travel, 127.6)
            brush.blob(
                ink.deep,
                [(-2, -8), (0, -6), (12, -4), (28, -4), (42, -7), (47, -10), (42, -1), (36, 0), (6, 0), (0, -2)])
            brush.shape(ink.accent, [(5, -14), (9, -19), (31, -19), (35, -14)])
            for index in 0..<4 {
                let left = 9 + Double(index) * 6
                brush.shape(ink.pale, [(left, -19), (left + 2.6, -19), (left + 2, -14), (left - 1, -14)])
            }
            for left in [6.4, 19.4, 32.6] { brush.box(ink.deep, left, -14, 1, 10) }
        }
    }
#endif
