#if os(iOS)
    import SwiftUI

    enum NativeSanMarinoScene {
        static func shade(_ ink: NativeCountryInk) -> Color { ink.stone.mix(with: ink.mid, by: 0.45) }
        static func dark(_ ink: NativeCountryInk) -> Color { ink.westernEuropeSand.mix(with: ink.mid, by: 0.42) }

        static let titano: NativeCountryDrawing = { context, ink in
            context.cloud(76, 34, width: 24, ink)
            context.westernEuropeShapes([
                (ink.mid, [(196, 90), (200, 62), (206, 54), (214, 52), (220, 56), (220, 100)])
            ])
            montale(context, ink)
            cesta(context, ink)
        }

        static func montale(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeTower(
                CGRect(x: 209, y: 32, width: 7, height: 22), light: ink.westernEuropeSand, shade: dark(ink))
            context.westernEuropeBars(ink.westernEuropeSand, [[208, 30.6, 9, 2.6]])
            context.westernEuropeBattlement(
                CGRect(x: 208, y: 28, width: 9, height: 2.8), count: 3, ink.westernEuropeSand)
            context.westernEuropeBars(ink.deep, [[211.6, 37, 1.6, 3.4]])
        }

        static func cesta(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeShapes([
                (
                    ink.stone,
                    [
                        (160, 100), (166, 74), (170, 56), (174, 44), (182, 40), (192, 41), (197, 48), (199, 66),
                        (203, 84), (206, 100),
                    ]
                ),
                (
                    shade(ink),
                    [
                        (186, 40.4), (192, 41), (197, 48), (199, 66), (203, 84), (206, 100), (188, 100), (190, 78),
                        (185, 60),
                    ]
                ),
                (ink.slope, [(172, 52), (177, 60), (174, 76), (180, 100), (168, 100), (170, 74)]),
                (
                    ink.westernEuropeForest,
                    [
                        (154, 114), (154, 104), (164, 84), (172, 88), (182, 82), (194, 90), (210, 88), (220, 94),
                        (220, 114),
                    ]
                ),
            ])
            context.westernEuropeTower(
                CGRect(x: 172, y: 34, width: 24, height: 9), light: ink.westernEuropeSand, shade: dark(ink))
            context.westernEuropeBattlement(
                CGRect(x: 172, y: 31.4, width: 24, height: 2.8), count: 6, ink.westernEuropeSand)
            context.westernEuropeTower(
                CGRect(x: 179, y: 14, width: 10, height: 22), light: ink.westernEuropeSand, shade: dark(ink))
            context.westernEuropeBars(ink.westernEuropeSand, [[177.6, 12.6, 12.8, 2.8]])
            context.westernEuropeBattlement(
                CGRect(x: 177.6, y: 10, width: 12.8, height: 2.8), count: 4, ink.westernEuropeSand)
            context.westernEuropeBars(
                ink.deep, [[182, 19, 1.8, 4], [186, 26, 1.6, 3.4], [175, 37, 1.6, 3], [192, 37, 1.4, 3]])
        }

        static let guaita: NativeCountryDrawing = { context, ink in
            crag(context, ink)
            rear(context, ink)
            fortress(context, ink)
            ring(context, ink)
        }

        static func crag(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeShapes([
                (
                    ink.stone,
                    [
                        (92, 118), (100, 98), (108, 82), (112, 66), (122, 58), (140, 54), (156, 55), (160, 62),
                        (161, 78), (165, 92), (170, 118),
                    ]
                ),
                (
                    shade(ink),
                    [
                        (150, 55), (156, 55), (160, 62), (161, 78), (165, 92), (170, 118), (150, 118), (153, 96),
                        (148, 76),
                    ]
                ),
                (ink.slope, [(120, 62), (126, 60), (124, 74), (130, 86), (126, 104), (114, 108), (118, 88)]),
                (ink.slope, [(138, 58), (143, 58), (141, 72), (146, 84), (141, 100), (134, 98), (138, 82), (135, 70)]),
            ])
            context.westernEuropeBars(
                ink.slope,
                [
                    [128, 70, 5, 0.9], [131, 79, 4, 0.9], [145, 66, 4, 0.9], [110, 88, 5, 0.9], [155, 84, 5, 0.9],
                    [130, 92, 4, 0.9],
                ])
            context.westernEuropeShapes([
                (ink.leaf, [(112, 66), (118, 60), (128, 57), (124, 63), (116, 69)])
            ])
        }

        static func rear(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeTower(
                CGRect(x: 124, y: 33, width: 8, height: 24), light: ink.westernEuropeSand, shade: dark(ink))
            context.westernEuropeArches(ink.deep, [[126.6, 36, 2.8, 5.4]])
            context.westernEuropeBars(ink.westernEuropeSand, [[123, 31, 10, 2.4]])
            context.westernEuropeBattlement(
                CGRect(x: 123, y: 28.6, width: 10, height: 2.6), count: 3, ink.westernEuropeSand)
        }
    }
#endif
