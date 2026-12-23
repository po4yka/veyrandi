#if os(iOS)
    import SwiftUI

    enum NativeSaoTomeScene {
        static let needle: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(ink.slope, [(60, 142), (84, 96), (104, 82), (126, 88), (150, 100), (170, 142)])
            context.westAfricaCurve(ink.mid, [(160, 142), (180, 92), (202, 74), (236, 66), (236, 142)])
            let shape = Path.westAfricaCurve([
                (122, 116), (129, 92), (132, 68), (135, 46), (138, 28), (144, 14), (152, 8), (160, 12), (166, 26),
                (169, 46),
                (173, 70), (178, 94), (188, 116),
            ])
            context.fill(shape, with: .color(ink.stone))
            var clipped = context
            clipped.clip(to: shape)
            clipped.westAfricaCurve(
                ink.ridge, [(154, 4), (158, 26), (154, 48), (162, 70), (160, 94), (168, 120), (200, 120), (190, 4)])
            for points in [
                [(143.0, 24.0), (141.0, 46.0), (138.0, 66.0)], [(149.0, 18.0), (148.0, 40.0), (146.0, 58.0)],
                [(142.0, 70.0), (139.0, 88.0), (134.0, 104.0)],
            ] {
                clipped.westAfricaLine(ink.pale, 2, points)
            }
            for (left, top, width) in [
                (138.0, 6.0, 15.0), (147.0, 4.0, 14.0), (130.0, 60.0, 9.0), (150.0, 52.0, 12.0), (164.0, 74.0, 10.0),
            ] {
                clipped.westAfricaOval(ink.leaf, left, top, width, 6)
            }
            context.cloud(100, 50, width: 36, ink)
            context.cloud(164, 34, width: 40, ink)
        }

        static let rainforest: NativeCountryDrawing = { context, ink in
            for (left, top, width) in [
                (76.0, 100.0, 24.0), (94.0, 94.0, 26.0), (114.0, 90.0, 28.0), (136.0, 94.0, 26.0), (156.0, 88.0, 28.0),
                (178.0, 82.0, 28.0), (200.0, 78.0, 30.0),
            ] {
                context.westAfricaOval(ink.westAfricaForest, left, top, width, 50)
            }
            for (left, top, width) in [
                (88.0, 108.0, 22.0), (106.0, 104.0, 24.0), (126.0, 106.0, 24.0), (146.0, 102.0, 26.0),
                (168.0, 100.0, 24.0), (188.0, 96.0, 34.0),
            ] {
                context.westAfricaOval(ink.leaf, left, top, width, 40)
            }
        }

        static let shore: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(ink.haze, [(70, 128), (92, 117), (130, 115), (180, 113), (236, 112), (236, 130)])
            context.palm(190, base: 118, height: 50, lean: -12, ink)
            context.palm(208, base: 117, height: 62, lean: -4, ink)
            context.water(top: 119, from: 26, ink)
            for (left, width, height) in [(196.0, 16.0, 7.0), (207.0, 20.0, 11.0)] {
                context.westAfricaCurve(
                    ink.deep,
                    [
                        (left, 131), (left + width * 0.3, 130 - height), (left + width * 0.7, 131 - height),
                        (left + width, 131),
                    ])
            }
            context.ground(ink)
        }

        static func canoe(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let local = context.westAfricaLocal(34 + 48 * travel, 127.4 + 0.6 * sin(travel * 10 * .pi))
            local.westAfricaLine(ink.deep, 1.2, [(16, -4), (17, -36)])
            local.westAfricaCurve(ink.accent, [(17.6, -36), (27, -24), (35, -10), (26, -8.6), (17, -8)])
            local.westAfricaShape(ink.pale, [(17.4, -22), (28.6, -21), (31.8, -15.4), (17.2, -15.4)])
            local.westAfricaLine(ink.deep, 1, [(16, -7.4), (36, -9.6)])
            local.westAfricaCurve(
                ink.ridge,
                [(-4, -7), (4, -4.4), (20, -4), (34, -4.6), (42, -7.4), (36, -0.6), (26, 0.8), (8, 0.8), (0, -1.4)])
        }
    }
#endif
