#if os(iOS)
    import SwiftUI

    enum NativeLiechtensteinScene {
        static let peaks: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 92, y: 40), radius: 10, ink)
            context.westernEuropeShapes([
                (
                    ink.slope,
                    [
                        (70, 116), (90, 92), (104, 78), (116, 64), (126, 48), (136, 36), (142, 30), (150, 40),
                        (158, 48), (168, 50), (180, 44), (192, 30), (200, 22), (208, 32), (220, 40), (220, 116),
                    ]
                ),
                (
                    ink.mid,
                    [(142, 30), (150, 40), (158, 48), (168, 50), (160, 70), (154, 90), (142, 90), (134, 74), (140, 52)]
                ),
                (ink.mid, [(200, 22), (208, 32), (220, 40), (220, 90), (204, 72), (206, 50), (198, 38)]),
                (
                    ink.pale,
                    [
                        (126, 48), (136, 36), (142, 30), (150, 40), (158, 48), (151, 48), (147, 43), (142, 48),
                        (137, 43), (130, 50), (124, 51),
                    ]
                ),
                (
                    ink.pale,
                    [
                        (184, 39), (192, 30), (200, 22), (208, 32), (214, 36), (208, 40), (203, 34), (198, 40),
                        (192, 37), (186, 43),
                    ]
                ),
                (
                    ink.westernEuropeForest,
                    [(56, 124), (74, 108), (92, 98), (108, 92), (124, 86), (150, 90), (190, 74), (220, 66), (220, 124)]
                ),
                (ink.leaf, [(48, 128), (72, 114), (98, 106), (126, 102), (160, 106), (220, 98), (220, 128)]),
            ])
        }

        static let castle: NativeCountryDrawing = { context, ink in
            rock(context, ink)
            keep(context, ink)
            residence(context, ink)
            walls(context, ink)
        }

        static func rock(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeShapes([
                (ink.stone, [(108, 110), (112, 96), (118, 88), (220, 84), (220, 112), (170, 114)]),
                (ink.slope, [(118, 88), (126, 88), (124, 98), (130, 106), (122, 112), (108, 110), (112, 96)]),
                (ink.slope, [(150, 90), (160, 90), (156, 100), (164, 112), (150, 113), (154, 102)]),
                (ink.slope, [(188, 88), (198, 88), (194, 98), (202, 112), (186, 112), (190, 100)]),
            ])
        }

        static func keep(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let dark = ink.stone.mix(with: ink.mid, by: 0.45)
            context.westernEuropeTower(CGRect(x: 156, y: 42, width: 22, height: 44), light: ink.stone, shade: dark)
            context.westernEuropeShapes([
                (ink.roof, [(153, 42.6), (162, 28), (168, 28), (168, 42.6)]),
                (ink.westernEuropeBrick, [(168, 28), (171, 28), (181, 42.6), (168, 42.6)]),
            ])
            context.westernEuropeBars(ink.accent, [[166, 23.6, 1, 5]])
            context.westernEuropeBars(ink.deep, [[160, 46, 3, 4.4], [171, 46, 3, 4.4], [165, 56, 2.6, 4]])
            for (left, top) in [(158.0, 53.0), (161.0, 61.0), (170.0, 54.0), (172.0, 60.0)] {
                context.westernEuropeBars(ink.slope, [[left, top, 4, 0.9]])
            }
        }

        static func residence(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            gable(context, ink, CGRect(x: 178, y: 60, width: 18, height: 26))
            context.westernEuropeTower(CGRect(x: 194, y: 62, width: 26, height: 26), light: ink.pale, shade: ink.stone)
            context.westernEuropeShape(ink.roof, [(192, 63), (198, 51), (220, 51), (220, 63)])
            context.westernEuropeTower(CGRect(x: 130, y: 66, width: 34, height: 22), light: ink.pale, shade: ink.haze)
            context.westernEuropeShape(ink.westernEuropeBrick, [(130, 66.6), (134, 55), (160, 55), (166, 66.6)])
            gable(context, ink, CGRect(x: 118, y: 64, width: 16, height: 25))
            for left in [138.0, 145.0, 152.0, 199.0, 206.0, 213.0] {
                for top in [69.0, 75.8] { shutter(context, ink, left: left, top: top) }
            }
        }

        static func shutter(_ context: GraphicsContext, _ ink: NativeCountryInk, left: Double, top: Double) {
            context.westernEuropeBars(ink.roof, [[left - 1, top, 5, 4.4]])
            context.westernEuropeBars(ink.deep, [[left + 0.2, top, 2.6, 4.4]])
        }
    }
#endif
