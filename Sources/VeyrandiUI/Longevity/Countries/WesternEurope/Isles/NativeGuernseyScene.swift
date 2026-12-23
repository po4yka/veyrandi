#if os(iOS)
    import SwiftUI

    enum NativeGuernseyScene {
        static let sea: NativeCountryDrawing = { context, ink in
            context.cloud(74, 40, width: 26, ink)
            context.water(top: 100, from: 18, ink)
            breakwater(context, ink)
        }

        static func breakwater(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeShapes([
                (ink.ridge, [(50, 107), (54, 103), (112, 103), (112, 107)]),
                (ink.stone, [(55, 96.6), (112, 96.6), (112, 104), (54, 104)]),
                (ink.pale, [(54.4, 95), (112, 95), (112, 97), (54.4, 97)]),
                (ink.pale, [(57.4, 95), (59, 80), (65, 80), (66.6, 95)]),
                (ink.stone, [(62.6, 80), (65, 80), (66.6, 95), (63, 95)]),
                (ink.deep, [(57.6, 78.8), (66.4, 78.8), (65.6, 80.4), (58.4, 80.4)]),
            ])
            context.westernEuropeBars(ink.accent, [[59.8, 74.6, 4.4, 4.2]])
            context.westernEuropeBars(ink.deep, [[61.6, 74.6, 0.8, 4.2], [61.2, 83.6, 1.8, 3]])
            context.dome(62, base: 74.8, width: 6, height: 3.4, ink.deep)
            context.westernEuropeArcade(
                ink.ridge, CGRect(x: 70, y: 98.6, width: 42, height: 5.4), count: 6, share: 0.56)
        }

        static let castle: NativeCountryDrawing = { context, ink in
            citadel(context, ink)
            upperWard(context, ink)
            lowerWall(context, ink)
            rocks(context, ink)
        }

        static func citadel(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeTower(CGRect(x: 160, y: 40, width: 30, height: 30), light: ink.pale, shade: ink.stone)
            context.westernEuropeBattlement(CGRect(x: 159, y: 36.4, width: 32, height: 4), count: 6, ink.pale)
            context.westernEuropeBars(ink.slope, [[159, 40.4, 32, 1.2], [160, 54, 30, 0.9]])
            context.westernEuropeTower(CGRect(x: 186, y: 32, width: 10, height: 38), light: ink.pale, shade: ink.stone)
            context.westernEuropeBattlement(CGRect(x: 185.2, y: 28.8, width: 11.6, height: 3.4), count: 3, ink.stone)
            context.westernEuropeBars(
                ink.deep,
                [
                    [165, 45, 2.4, 4.6], [172, 45, 2.4, 4.6], [179, 45, 2.4, 4.6], [189.6, 37, 1.8, 4],
                    [189.6, 47, 1.8, 4],
                ])
        }

        static func upperWard(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let hall = CGRect(x: 142, y: 63, width: 32, height: 14),
                lodge = CGRect(x: 192, y: 64, width: 20, height: 13)
            for (frame, chimney) in [(hall, 146.0), (lodge, 206.0)] {
                context.fill(.box(chimney, frame.minY - 10.4, 3.4, 6), with: .color(ink.stone))
                context.westernEuropeTower(frame, light: ink.haze, shade: ink.stone)
                context.hip(frame, height: 7, ink.roof)
                context.westernEuropeShape(
                    ink.westernEuropeBrick,
                    [
                        (frame.maxX - frame.width * 0.38, frame.minY),
                        (frame.maxX - frame.width * 0.38, frame.minY - 7),
                        (frame.maxX - 4, frame.minY - 7), (frame.maxX + 2.5, frame.minY),
                    ])
                context.windows(
                    CGRect(x: frame.minX + 1, y: frame.minY + 2, width: frame.width - 2, height: 6),
                    columns: Int(frame.width / 6), rows: 1, ink.deep)
            }
            context.westernEuropeShapes([
                (ink.stone, [(117, 96), (121, 73), (212, 73), (217, 96)]),
                (ink.slope, [(176, 73), (212, 73), (217, 96), (179, 96)]),
            ])
            context.westernEuropeBattlement(CGRect(x: 121, y: 70, width: 55, height: 3.4), count: 9, ink.stone)
            context.westernEuropeBattlement(CGRect(x: 179, y: 70, width: 33, height: 3.4), count: 6, ink.slope)
            context.westernEuropeTower(CGRect(x: 124, y: 57, width: 14, height: 33), light: ink.pale, shade: ink.stone)
            context.fill(.box(122.8, 55, 16.4, 3), with: .color(ink.pale))
            context.westernEuropeBattlement(CGRect(x: 122.8, y: 52, width: 16.4, height: 3.2), count: 4, ink.pale)
            context.westernEuropeBars(ink.slope, [[124, 58, 14, 1]])
            context.westernEuropeBars(ink.deep, [[129, 63, 2, 5], [129, 76, 2, 5]])
        }

        static func lowerWall(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeShapes([
                (ink.pale, [(100, 112), (105, 87), (150, 87), (150, 112)]),
                (ink.slope, [(150, 112), (150, 90), (166, 90), (166, 112)]),
                (ink.haze, [(166, 112), (166, 89), (194, 89), (194, 112)]),
                (ink.stone, [(194, 112), (194, 91), (220, 91), (220, 112)]),
            ])
            context.westernEuropeBattlement(CGRect(x: 105, y: 83.6, width: 45, height: 3.6), count: 8, ink.pale)
            context.westernEuropeBattlement(CGRect(x: 167, y: 85.6, width: 27, height: 4), count: 5, ink.haze)
            context.westernEuropeBattlement(CGRect(x: 197, y: 87.6, width: 23, height: 4), count: 5, ink.stone)
            context.westernEuropeBars(
                ink.stone,
                [
                    [110, 93, 9, 0.9], [126, 97, 11, 0.9], [108, 101, 8, 0.9], [134, 91.6, 9, 0.9], [172, 95, 10, 0.9],
                    [180, 101, 9, 0.9],
                ])
            context.westernEuropeArches(ink.deep, [[153.6, 97, 8.6, 12]])
            context.westernEuropeBars(ink.deep, [[140, 96, 2.6, 4], [184, 93.6, 2.6, 4], [204, 98, 2.6, 4]])
        }

        static func rocks(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeShapes([
                (
                    ink.ridge,
                    [
                        (86, 118), (92, 110), (100, 106), (108, 109), (116, 106), (128, 110), (142, 105), (156, 109),
                        (170, 104), (186, 109), (202, 105), (220, 108), (220, 122), (86, 122),
                    ]
                ),
                (ink.mid, [(100, 106), (108, 109), (104, 118), (92, 118)]),
                (ink.mid, [(142, 105), (156, 109), (150, 120), (136, 120)]),
                (ink.mid, [(170, 104), (186, 109), (180, 120), (166, 116)]),
            ])
        }
    }
#endif
