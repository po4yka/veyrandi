#if os(iOS)
    import SwiftUI

    enum NativeMonacoScene {
        static let bay: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 72, y: 42), radius: 9, ink)
            context.westernEuropeShapes([
                (
                    ink.slope,
                    [
                        (52, 106), (64, 92), (74, 82), (84, 68), (92, 62), (104, 60), (118, 64), (140, 70), (220, 74),
                        (220, 106),
                    ]
                ),
                (ink.mid, [(92, 62), (104, 60), (118, 64), (124, 106), (96, 106), (102, 82)]),
                (ink.leaf, [(52, 106), (64, 96), (78, 92), (90, 95), (104, 90), (124, 96), (124, 106)]),
            ])
            for (left, top, width) in [(66.0, 98.0, 6.0), (76.0, 96.0, 7.0)] {
                context.westernEuropeTower(
                    CGRect(x: left, y: top, width: width, height: 108 - top), light: ink.haze, shade: ink.stone)
                context.westernEuropeBars(ink.roof, [[left - 0.6, top - 1.6, width + 1.2, 2]])
            }
            context.water(top: 105, from: 20, ink)
        }

        static let museum: NativeCountryDrawing = { context, ink in
            cliff(context, ink)
            wings(context, ink)
            arches(context, ink)
            center(context, ink)
            planting(context, ink)
        }

        static func cliff(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let light = ink.westernEuropeGranite, shade = ink.westernEuropeBrick
            context.westernEuropeShapes([
                (
                    light,
                    [
                        (78, 122), (82, 112), (88, 104), (90, 92), (96, 82), (104, 78), (220, 78), (220, 122),
                    ]
                ),
                (shade, [(96, 82), (104, 78), (112, 80), (108, 94), (114, 106), (108, 122), (98, 122), (102, 100)]),
                (shade, [(122, 86), (134, 92), (128, 104), (136, 122), (122, 122), (118, 100)]),
                (shade, [(144, 94), (154, 96), (152, 110), (156, 122), (142, 122), (146, 108)]),
                (shade, [(178, 96), (190, 92), (186, 108), (194, 122), (176, 122), (174, 106)]),
                (shade, [(204, 90), (220, 88), (220, 122), (208, 122), (202, 104)]),
            ])
        }

        static func wings(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeShapes([
                (
                    ink.haze,
                    [
                        (110, 36), (216, 36), (216, 90), (206, 92), (196, 90), (186, 96), (142, 96), (130, 91),
                        (122, 86), (110, 86),
                    ]
                ),
                (ink.stone, [(204, 36), (216, 36), (216, 90), (206, 92)]),
                (ink.pale, [(107.6, 35), (218.4, 35), (217, 38), (109, 38)]),
                (ink.pale, [(109, 60.6), (217, 60.6), (217, 63), (109, 63)]),
            ])
            context.westernEuropeBars(ink.pale, [[110, 31, 106, 1.2]])
            for index in 0..<22 where index < 9 || index > 12 {
                context.westernEuropeBars(ink.pale, [[110.2 + Double(index) * 4.94, 31, 1.6, 4]])
            }
            for start in [112.4, 177.0] {
                for index in 0..<6 {
                    let left = start + Double(index) * 6.1
                    context.westernEuropeBars(ink.ridge, [[left, 41, 3.2, 4.4]])
                    context.westernEuropeArches(ink.pale, [[left - 0.7, 47.8, 4.6, 10.4]])
                    context.westernEuropeArches(ink.ridge, [[left, 48.8, 3.2, 9.4]])
                }
                context.westernEuropeBars(ink.stone, [[start - 1, 58.2, 37, 1]])
            }
        }

        static func arches(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            for start in [112.0, 176.6] {
                for index in 0..<3 {
                    let left = start + Double(index) * 12.4
                    context.westernEuropeArches(ink.pale, [[left, 65, 11, 18]])
                    context.westernEuropeArches(ink.deep, [[left + 1.5, 66.8, 8, 16.2]])
                    context.westernEuropeBars(ink.stone, [[left + 4.9, 68, 1.2, 15], [left + 1.5, 74, 8, 1]])
                }
            }
        }

        static func center(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeShapes([
                (ink.pale, [(150, 29), (174, 29), (174, 106), (150, 106)]),
                (ink.stone, [(170, 29), (174, 29), (174, 106), (170, 106)]),
                (ink.haze, [(148.4, 29.6), (162, 21), (175.6, 29.6)]),
                (ink.stone, [(148, 28.8), (176, 28.8), (176, 31), (148, 31)]),
                (ink.stone, [(149, 60.6), (175, 60.6), (175, 63), (149, 63)]),
                (ink.stone, [(149, 86), (175, 86), (175, 88), (149, 88)]),
            ])
            context.disc(CGPoint(x: 162, y: 26.4), 1.6, ink.ridge)
            context.westernEuropeBars(ink.haze, [[151.4, 32, 2, 28], [167, 32, 2, 28]])
            context.westernEuropeArches(ink.deep, [[155, 34, 3, 9], [160.4, 34, 3, 9]])
            context.westernEuropeArches(ink.deep, [[155, 47, 11, 12]])
            context.westernEuropeBars(ink.pale, [[158.4, 47, 1.2, 12], [161.6, 47, 1.2, 12]])
            context.westernEuropeArches(ink.deep, [[154.6, 67, 12, 17]])
            context.westernEuropeBars(ink.stone, [[160, 68, 1.2, 16], [154.6, 75, 12, 1]])
            context.westernEuropeArches(ink.ridge, [[156.6, 91, 8, 13]])
        }

        static func planting(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            for (left, base, width) in [
                (98.0, 82.0, 15.0), (91.0, 93.0, 12.0), (118.0, 90.0, 11.0), (200.0, 96.0, 14.0),
            ] {
                context.westernEuropeBush(CGPoint(x: left, y: base), width: width, bloom: nil, ink)
            }
            for (left, height) in [(94.0, 24.0), (103.0, 30.0)] {
                context.westernEuropeLine(ink.westernEuropeTar, 1.4, [(left, 80), (left + 1.4, 80 - height)])
                context.westernEuropeCurve(
                    ink.leaf,
                    [
                        (left - 8, 81 - height), (left - 3, 76.6 - height), (left + 3, 75 - height),
                        (left + 9, 78 - height),
                        (left + 10, 81 - height), (left + 1, 82.4 - height),
                    ])
                context.westernEuropeCurve(
                    ink.westernEuropeForest,
                    [
                        (left + 1, 80 - height), (left + 9, 78.6 - height), (left + 10, 81 - height),
                        (left + 1, 82.4 - height),
                    ])
            }
        }
    }
#endif
