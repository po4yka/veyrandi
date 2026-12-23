#if os(iOS)
    import SwiftUI

    enum NativePhilippinesScene {
        static let peaks: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.haze,
                .eastAsiaLand([(80, 132), (104, 70), (124, 38), (140, 26), (158, 34), (178, 16), (198, 10), (220, 24)]))
            context.eastAsiaFill(
                ink.slope, .eastAsiaLand([(60, 132), (90, 90), (116, 60), (136, 48), (160, 54), (190, 34), (220, 30)]))

        }

        static let terraces: NativeCountryDrawing = { context, ink in
            let paddies = [ink.leaf, ink.pale, ink.leaf.mix(with: ink.pale, by: 0.4)]
            for band in 0..<10 {
                let step = Double(band), left = 128 - step * 11.4, top = 44 + step * 8.6, bend = 5 * sin(step * 0.8)
                let edge = [
                    (left, top + 5), (left + 6, top + 1), (left + 30 + bend, top - 2 + bend * 0.4),
                    (166 + bend * 2, top + 4),
                    (194 - bend, top - 3), (222, top + 2),
                ]
                context.eastAsiaFill(paddies[band % 3], .eastAsiaLand(edge))
                context.eastAsiaFill(
                    ink.leaf.mix(with: ink.deep, by: band.isMultiple(of: 2) ? 0.3 : 0.42),
                    .eastAsiaLand(edge.map { ($0.0 + 1, $0.1 + 3.4) }))
            }
        }

        static let huts: NativeCountryDrawing = { context, ink in
            hut(&context, ink, CGPoint(x: 134, y: 90), 0.52)
            hut(&context, ink, CGPoint(x: 206, y: 76), 0.5)
            for (center, base, width) in [(158.0, 131.0, 18.0), (218.0, 130.0, 22.0), (64.0, 131.0, 16.0)] {
                context.eastAsiaBush(center, base: base, width: width, ink.leaf)
            }
            hut(&context, ink, CGPoint(x: 188, y: 130), 1)
            context.ground(ink)
        }

        static func jeepney(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 34 + 70 * travel
            context.eastAsiaFill(
                ink.accent, .polygon([(left + 1, 109.4), (left + 3, 107), (left + 37, 107), (left + 40, 109.4)]))
            context.eastAsiaFill(
                ink.roof, .box(left + 3, 105, 26, 1.1), .box(left + 6, 105, 1, 2.4), .box(left + 16, 105, 1, 2.4),
                .box(left + 26, 105, 1, 2.4))
            context.eastAsiaFill(ink.deep, .box(left + 2, 109.4, 35, 8))
            for post in 0..<6 { context.eastAsiaFill(ink.pale, .box(left + 1.4 + Double(post) * 5.6, 109, 1.3, 9)) }
            context.eastAsiaFill(
                ink.pale,
                .polygon([
                    (left + 29, 109.4), (left + 31, 109.4), (left + 38, 117), (left + 49, 117.4), (left + 51, 119),
                    (left + 51, 125.6), (left, 125.6), (left, 116.6), (left + 29, 116.6),
                ]))
            context.eastAsiaFill(
                ink.stone, .polygon([(left + 32.6, 110.6), (left + 36.4, 116.4), (left + 32.6, 116.4)]))
            context.eastAsiaFill(ink.accent, .box(left, 118.2, 38, 2))
            context.eastAsiaFill(
                ink.roof,
                .polygon([
                    (left, 121), (left + 34, 121), (left + 41, 119), (left + 50, 119.4), (left + 50, 120.8),
                    (left + 41, 121), (left + 35, 123.4), (left, 123.4),
                ]))
            context.eastAsiaFill(ink.deep, .box(left + 49.6, 119.4, 1.8, 5))
            context.eastAsiaFill(ink.stone, .box(left + 47, 124.4, 6, 1.8), .box(left - 2, 124.4, 4, 1.8))
            for wheel in [10.0, 41.0] {
                context.disc(CGPoint(x: left + wheel, y: 125.2), 4, ink.deep)
                context.disc(CGPoint(x: left + wheel, y: 125.2), 1.6, ink.pale)
            }
        }

        private static func hut(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, _ scale: Double
        ) {
            var context = context
            context.translateBy(x: foot.x, y: foot.y)
            context.scaleBy(x: scale, y: scale)
            let thatch = ink.accent.mix(with: ink.deep, by: 0.3), shade = ink.accent.mix(with: ink.deep, by: 0.48)
            for post in [-13.0, -5, 4, 12] {
                context.eastAsiaFill(ink.deep, .box(post - 1.1, -18, 2.4, 18))
                context.eastAsiaFill(ink.stone, .box(post - 3, -15, 6, 2))
            }
            context.eastAsiaFill(ink.stone, .box(-18, -20, 36, 2.6))
            context.eastAsiaFill(ink.pale, .polygon([(-15, -20), (-17, -30), (17, -30), (15, -20)]))
            for plank in 0..<7 { context.eastAsiaFill(ink.stone, .box(-13 + Double(plank) * 4.2, -29, 1.2, 9)) }
            context.eastAsiaFill(ink.deep, .box(-3.4, -29, 6.8, 9))
            context.eastAsiaFill(thatch, .polygon([(-25, -25), (-22, -29), (-3, -60), (3, -60), (22, -29), (25, -25)]))
            context.eastAsiaFill(shade, .polygon([(1, -60), (3, -60), (22, -29), (25, -25), (9, -25)]))
            for row in 0..<3 {
                let half = 9 + Double(row) * 5.4, top = -50 + Double(row) * 8.6
                context.eastAsiaFill(shade, .box(-half, top, half * 1.2, 1.2))
            }
            context.eastAsiaFill(ink.deep, .box(-4.4, -61.4, 8.8, 2.2))
            context.eastAsiaLine(ink.stone, [(-12, 0), (-7, -19)], width: 1.4)
        }
    }

    enum NativeTimorScene {
        static let mountains: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.haze,
                .polygon([
                    (56, 120), (78, 92), (96, 74), (112, 56), (124, 48), (136, 58), (152, 50), (170, 36), (184, 44),
                    (200, 38), (220, 52), (220, 120),
                ]))
            context.eastAsiaFill(
                ink.slope,
                .polygon([
                    (34, 126), (66, 104), (88, 94), (104, 78), (118, 74), (134, 86), (156, 80), (176, 66), (196, 72),
                    (220, 62), (220, 126),
                ]))
            context.eastAsiaFill(
                ink.mid.mix(with: ink.pale, by: 0.2),
                .polygon([(118, 74), (134, 86), (142, 104), (146, 120), (116, 120), (124, 98)]),
                .polygon([(176, 66), (196, 72), (206, 96), (210, 120), (176, 120), (186, 90)]))
        }

        static let houses: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.leaf.mix(with: ink.deep, by: 0.35),
                .eastAsiaLand([(48, 120), (74, 110), (104, 104), (150, 102), (220, 98)], floor: 120))
            for (center, base, height) in [(84.0, 114.0, 40.0), (98.0, 111.0, 30.0), (210.0, 108.0, 46.0)] {
                context.palm(center, base: base, height: height, lean: center > 200 ? -3 : 3, ink)
            }
            house(&context, ink, CGPoint(x: 134, y: 108), 0.6)
            house(&context, ink, CGPoint(x: 176, y: 111), 1)
        }

        static let beach: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.accent.mix(with: ink.pale, by: 0.66),
                .eastAsiaLand([(34, 126), (64, 114), (110, 109), (160, 111), (220, 108)], floor: 126))
            context.eastAsiaFill(
                ink.mid, .eastAsiaLand([(16, 132), (44, 119), (90, 115), (150, 117), (220, 114)]))
            for (left, top, width) in [
                (56.0, 121.0, 14.0), (104.0, 126.0, 18.0), (150.0, 120.6, 14.0), (196.0, 125.0, 16.0),
            ] {
                context.eastAsiaFill(ink.pale, .box(left, top, width, 0.9))
            }
            context.ground(ink)
        }

        static func crocodile(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 36 + 108 * travel, sway = 1.6 * sin(travel * 31.4), dark = ink.leaf.mix(with: ink.deep, by: 0.45)
            context.eastAsiaFill(
                ink.leaf,
                .polygon([
                    (left, 121.6 + sway), (left + 10, 120.6), (left + 22, 118), (left + 34, 117.4), (left + 42, 118.6),
                    (left + 46, 116.6), (left + 50, 117), (left + 53, 119.4), (left + 63, 120.2), (left + 65, 122),
                    (left + 63, 123.8), (left + 48, 125), (left + 22, 125), (left + 10, 123.6),
                ]))
            for scute in 0..<9 {
                let place = left + 6 + Double(scute) * 4
                let top = 121 - 3.6 * min(Double(scute) / 5, 1)
                context.eastAsiaFill(
                    dark, .polygon([(place - 1.9, top + 1), (place + 0.4, top - 2), (place + 2.2, top + 0.8)]))
            }
            context.eastAsiaFill(
                dark, .polygon([(left + 50, 122.2), (left + 64.6, 121.8), (left + 64, 122.9), (left + 50, 123.2)]))
            for tooth in 0..<4 {
                let place = left + 53 + Double(tooth) * 2.8
                context.eastAsiaFill(ink.pale, .polygon([(place, 122.2), (place + 1.8, 122.2), (place + 0.9, 124)]))
            }
            context.disc(CGPoint(x: left + 48.6, y: 118.2), 1.2, ink.accent)
            context.eastAsiaFill(ink.pale, .box(left + 14, 125.2, 40, 0.9), .box(left - 6, 126.8, 24, 0.9))
        }

        private static func house(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, _ scale: Double
        ) {
            var context = context
            context.translateBy(x: foot.x, y: foot.y)
            context.scaleBy(x: scale, y: scale)
            let thatch = ink.accent.mix(with: ink.deep, by: 0.34), shade = ink.accent.mix(with: ink.deep, by: 0.52)
            for post in [-11.0, -4, 4, 11] {
                context.eastAsiaFill(ink.deep, .box(post - 1.2, -26, 2.4, 26))
                context.eastAsiaFill(ink.stone, .box(post - 3.2, -24, 6.4, 2))
            }
            context.eastAsiaLine(ink.stone, [(-17, 0), (-8, -26)], width: 1.4)
            context.eastAsiaFill(ink.stone, .box(-16, -28, 32, 2.8))
            context.eastAsiaFill(ink.pale, .polygon([(-13, -28), (-16, -44), (16, -44), (13, -28)]))
            context.eastAsiaFill(ink.stone, .polygon([(5, -44), (16, -44), (13, -28), (5, -28)]))
            context.eastAsiaFill(ink.roof, .box(-15, -40, 30, 1.6), .box(-13.6, -32, 27.2, 1.6))
            context.eastAsiaFill(ink.deep, .box(-3, -39, 6, 11))
            context.eastAsiaFill(
                thatch,
                .polygon([(-21, -42), (-17, -56), (-13, -74), (-11, -88), (11, -88), (13, -74), (17, -56), (21, -42)]))
            context.eastAsiaFill(
                shade, .polygon([(5, -88), (11, -88), (13, -74), (17, -56), (21, -42), (9, -42), (7, -64)]))
            for row in 0..<4 {
                context.eastAsiaFill(shade, .box(-12 - Double(row) * 1.9, -78 + Double(row) * 9, 13, 1.2))
            }
            context.eastAsiaFill(
                ink.deep, .polygon([(-15, -93), (-11, -88.6), (11, -88.6), (15, -93), (12, -86.6), (-12, -86.6)]))
            for shell in [-6.0, 0, 6] { context.disc(CGPoint(x: shell, y: -90.4), 1.7, ink.pale) }
        }
    }

    enum NativeVietnamScene {
        static let islands: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 108, y: 42), radius: 14, ink)
            for frame in [
                CGRect(x: 60, y: 82, width: 26, height: 30), CGRect(x: 82, y: 68, width: 30, height: 44),
                CGRect(x: 126, y: 50, width: 34, height: 62), CGRect(x: 196, y: 44, width: 36, height: 68),
            ] { context.eastAsiaFill(ink.slope, karst(frame)) }
        }

        static let karsts: NativeCountryDrawing = { context, ink in
            for frame in [
                CGRect(x: 104, y: 72, width: 30, height: 46), CGRect(x: 186, y: 58, width: 42, height: 60),
                CGRect(x: 146, y: 24, width: 46, height: 94),
            ] {
                let shape = karst(frame)
                context.eastAsiaFill(ink.mid, shape)
                var face = context
                face.clip(to: shape)
                let left = frame.minX, top = frame.minY, width = frame.width, height = frame.height
                face.eastAsiaFill(
                    ink.stone,
                    .polygon([
                        (left, top), (left + width * 0.5, top), (left + width * 0.42, top + height * 0.3),
                        (left + width * 0.56, top + height * 0.5),
                        (left + width * 0.4, top + height * 0.74), (left + width * 0.48, top + height),
                        (left, top + height),
                    ]))
                face.eastAsiaFill(
                    ink.leaf,
                    .polygon([
                        (left, top), (left + width, top), (left + width, top + height * 0.5),
                        (left + width * 0.88, top + height * 0.36),
                        (left + width * 0.76, top + height * 0.46), (left + width * 0.6, top + height * 0.24),
                        (left + width * 0.46, top + height * 0.34), (left + width * 0.3, top + height * 0.2),
                        (left + width * 0.16, top + height * 0.4), (left, top + height * 0.34),
                    ]))
                face.eastAsiaFill(ink.ridge, .box(left, top + height - 6, width, 6))
                context.eastAsiaBush(left + width * 0.72, base: top + height * 0.7, width: width * 0.3, ink.leaf)
                context.eastAsiaBush(left + width * 0.22, base: top + height * 0.62, width: width * 0.24, ink.leaf)
            }
        }

        static let bay: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(ink.mid, .polygon([(22, 132), (36, 112), (220, 112), (220, 132)]))
            context.eastAsiaFill(
                ink.stone,
                .polygon([(76, 115), (79, 106), (74, 99), (78, 92), (85, 90), (89, 95), (87, 102), (88, 115)]),
                .polygon([(92, 115), (92, 104), (89, 98), (93, 93), (101, 95), (105, 102), (101, 108), (104, 115)]))
            context.eastAsiaFill(
                ink.ridge, .polygon([(84, 115), (83, 104), (85, 90), (89, 95), (87, 102), (88, 115)]),
                .polygon([(99, 115), (97, 105), (101, 95), (105, 102), (101, 108), (104, 115)]))
            for (left, top, width) in [
                (48.0, 119.0, 16.0), (112.0, 117.0, 18.0), (152.0, 124.0, 16.0), (198.0, 119.0, 14.0),
            ] {
                context.eastAsiaFill(ink.pale, .box(left, top, width, 0.9))
            }
            context.ground(ink)
        }

        static func junk(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 40 + 96 * travel
            for (mast, height, width) in [(9.0, 24.0, 12.0), (25.0, 34.0, 17.0), (42.0, 27.0, 13.0)] {
                let center = left + mast, base = 114.0
                context.eastAsiaFill(ink.deep, .box(center - 0.6, base - height - 2, 1.2, height + 4))
                context.eastAsiaFill(
                    ink.accent,
                    .polygon([
                        (center - width * 0.42, base - 1), (center - width * 0.46, base - height * 0.8),
                        (center - width * 0.1, base - height),
                        (center + width * 0.36, base - height * 0.72), (center + width * 0.56, base - height * 0.36),
                        (center + width * 0.54, base - 1),
                    ]))
                for batten in 1..<5 {
                    let share = Double(batten) / 5.4
                    context.eastAsiaLine(
                        ink.roof,
                        [
                            (center - width * 0.44, base - 1 - height * 0.8 * share),
                            (center + width * (0.56 - 0.18 * share * share), base - 1 - height * 0.72 * share),
                        ], width: 1)
                }
            }
            context.eastAsiaFill(
                ink.roof,
                .polygon([
                    (left - 3, 111), (left + 6, 115.6), (left + 42, 115.6), (left + 54, 110.6), (left + 48, 126),
                    (left + 4, 126),
                ]))
            context.eastAsiaFill(ink.pale, .box(left + 7, 113, 34, 3))
            context.windows(CGRect(x: left + 7, y: 112.6, width: 34, height: 3.6), columns: 8, rows: 1, ink.deep)
            context.eastAsiaFill(
                ink.accent, .polygon([(left - 1, 117.4), (left + 51, 117.4), (left + 50.4, 119), (left, 119)]))
        }

        private static func karst(_ frame: CGRect) -> Path {
            let shares = [
                (0.0, 1.0), (0.02, 0.62), (0.08, 0.34), (0.22, 0.08), (0.44, 0.0), (0.68, 0.02), (0.88, 0.2),
                (0.97, 0.54), (1.0, 1.0),
            ]
            return .eastAsiaLand(
                shares.map { (Double(frame.minX + $0.0 * frame.width), Double(frame.minY + $0.1 * frame.height)) },
                floor: frame.maxY)
        }
    }
#endif
