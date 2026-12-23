#if os(iOS)
    import SwiftUI

    enum NativeJerseyScene {
        static let sunset: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 122, y: 58), radius: 14, ink)
            context.cloud(66, 40, width: 24, ink)
            context.water(top: 100, from: 20, ink)
            context.westernEuropeBars(ink.haze, [[112, 103, 20, 1.2], [108, 107, 26, 1.2]])
            for frame in [
                CGRect(x: 104, y: 95.6, width: 7, height: 5),
                CGRect(x: 110, y: 92, width: 13, height: 9),
            ] {
                context.westernEuropeRock(frame, light: ink.westernEuropeGranite, shade: ink.westernEuropeBrick)
            }
        }

        static let lighthouse: NativeCountryDrawing = { context, ink in
            tower(context, ink)
            lantern(context, ink)
            platform(context, ink)
            tors(context, ink)
        }

        static func tower(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeShapes([
                (ink.pale, [(152, 82), (155.6, 44), (174.4, 44), (178, 82)]),
                (ink.stone, [(166.6, 44), (174.4, 44), (178, 82), (167.6, 82)]),
                (ink.slope, [(155.8, 45.4), (174.2, 45.4), (174.4, 47), (155.6, 47)]),
                (ink.pale, [(152.4, 40), (177.6, 40), (174.4, 45), (155.6, 45)]),
                (ink.stone, [(167, 40), (177.6, 40), (174.4, 45), (167, 45)]),
                (ink.deep, [(151.6, 38.4), (178.4, 38.4), (178.4, 40.2), (151.6, 40.2)]),
            ])
            context.westernEuropeBars(ink.deep, [[152, 33.6, 26, 0.9]])
            for index in 0..<8 { context.westernEuropeBars(ink.deep, [[152 + Double(index) * 3.6, 33.6, 0.8, 5]]) }
            context.westernEuropeBars(ink.pale, [[160, 50, 6.4, 8.4], [159.4, 65, 6.8, 17]])
            context.westernEuropeBars(ink.deep, [[161.2, 51.2, 4, 6]])
            context.westernEuropeArches(ink.deep, [[160.6, 68, 5, 14]])
            context.westernEuropeBars(ink.stone, [[154.6, 61.6, 21.6, 1.2]])
        }

        static func lantern(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeBars(ink.pale, [[158, 32, 14, 6.4]])
            context.westernEuropeBars(ink.stone, [[166.4, 32, 5.6, 6.4]])
            context.westernEuropeBars(ink.accent, [[159, 21, 12, 11]])
            context.westernEuropeBars(ink.accent.mix(with: ink.pale, by: 0.45), [[163, 21, 4, 11]])
            for left in [159.0, 162.6, 166.2, 169.8] { context.westernEuropeBars(ink.deep, [[left, 21, 1, 11]]) }
            context.westernEuropeBars(
                ink.deep, [[159, 26, 12, 0.8], [157.4, 31.2, 15.2, 1.4], [157.6, 19.8, 14.8, 1.6]])
            context.dome(165, base: 20.2, width: 13, height: 6.6, ink.roof)
            context.westernEuropeShape(
                ink.westernEuropeBrick, [(166.4, 13.8), (169.8, 16), (171.4, 20.2), (166.4, 20.2)])
            context.disc(CGPoint(x: 165, y: 12.6), 1.6, ink.deep)
            context.westernEuropeBars(ink.deep, [[164.6, 6.4, 0.8, 6]])
        }

        static func platform(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeTower(CGRect(x: 184, y: 70, width: 22, height: 12), light: ink.pale, shade: ink.stone)
            context.westernEuropeShapes([
                (ink.ridge, [(181.6, 70), (187, 62.4), (203, 62.4), (208.4, 70)]),
                (ink.deep, [(198, 62.4), (203, 62.4), (208.4, 70), (198, 70)]),
                (ink.stone, [(188, 65), (188, 58.6), (191.6, 58.6), (191.6, 65)]),
            ])
            context.westernEuropeBars(ink.deep, [[187, 73, 3, 4.4], [193, 73, 3, 9], [200, 73, 3, 4.4]])
            context.westernEuropeBars(ink.pale, [[142, 80, 66, 6]])
            context.westernEuropeBars(ink.stone, [[178, 80, 30, 6], [142, 85, 66, 1.4]])
            context.westernEuropeBars(ink.deep, [[142, 75.4, 10, 0.8]])
            for left in [142.0, 146.6, 151.2] { context.westernEuropeBars(ink.deep, [[left, 75.4, 0.8, 5]]) }
        }

        static func tors(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let light = ink.westernEuropeGranite, shade = ink.westernEuropeBrick,
                middle = light.mix(with: shade, by: 0.5)
            context.westernEuropeShapes([
                (
                    middle,
                    [
                        (108, 124), (114, 110), (119, 108), (123, 97), (130, 95), (134, 86), (140, 83), (168, 85),
                        (208, 84), (214, 92), (220, 94), (220, 132), (100, 132),
                    ]
                ),
                (light, [(119, 108), (123, 97), (130, 95), (128, 108), (132, 122), (118, 126)]),
                (light, [(134, 86), (140, 83), (152, 84.6), (148, 98), (152, 112), (138, 116), (136, 100)]),
                (light, [(164, 86), (180, 85.4), (178, 96), (184, 108), (168, 112), (162, 98)]),
                (light, [(196, 85), (208, 84), (214, 92), (210, 106), (200, 108), (194, 96)]),
                (shade, [(130, 95), (134, 86), (136, 100), (138, 116), (132, 122), (128, 108)]),
                (shade, [(152, 84.6), (164, 86), (162, 98), (168, 112), (152, 112), (148, 98)]),
                (shade, [(180, 85.4), (196, 85), (194, 96), (200, 108), (184, 108), (178, 96)]),
                (shade, [(214, 92), (220, 94), (220, 118), (208, 116), (210, 106)]),
                (shade, [(108, 124), (114, 110), (119, 108), (118, 126), (104, 130)]),
            ])
        }
    }
#endif
