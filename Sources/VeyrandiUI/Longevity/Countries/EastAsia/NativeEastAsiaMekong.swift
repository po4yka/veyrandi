#if os(iOS)
    import SwiftUI

    enum NativeThailandScene {
        static let skyline: NativeCountryDrawing = { context, ink in

            context.eastAsiaFill(
                ink.leaf.mix(with: ink.deep, by: 0.35),
                .eastAsiaLand(
                    [(48, 122), (64, 106), (82, 102), (110, 98), (150, 94), (190, 96), (220, 92)], floor: 122))
            for (center, base, height) in [(70.0, 118.0, 24.0), (214.0, 116.0, 36.0)] {
                context.palm(center, base: base, height: height, ink)
            }
        }

        static let temple: NativeCountryDrawing = { context, ink in
            for center in [124.0, 196.0] {
                prang(&context, ink, CGPoint(x: center, y: 108), CGSize(width: 24, height: 58))
            }
            for (half, top, height) in [(46.0, 102.0, 10.0), (36.0, 94.0, 9.0), (27.0, 86.0, 9.0), (20.0, 78.0, 9.0)] {
                context.eastAsiaFill(
                    ink.pale,
                    .polygon([
                        (160 - half, top), (160 + half, top), (160 + half + 3, top + height),
                        (160 - half - 3, top + height),
                    ]))
                context.eastAsiaFill(
                    ink.stone,
                    .polygon([
                        (160 + half * 0.4, top), (160 + half, top), (160 + half + 3, top + height),
                        (160 + half * 0.4, top + height),
                    ]))
                context.eastAsiaFill(ink.mid, .box(160 - half - 1, top, half * 2 + 2, 1.3))
                for spot in 0..<Int(half / 3.4) {
                    context.disc(CGPoint(x: 160 - half + 3 + Double(spot) * 7, y: top + 4.8), 1.1, ink.roof)
                }
            }
            prang(&context, ink, CGPoint(x: 160, y: 80), CGSize(width: 30, height: 70))
            context.eastAsiaFill(ink.haze, .polygon([(155, 78), (165, 78), (168, 112), (152, 112)]))
            for step in 0..<10 {
                let place = Double(step)
                context.eastAsiaFill(ink.mid, .box(154.8 - place * 0.24, 80 + place * 3.2, 10.4 + place * 0.48, 0.9))
            }
        }

        static let river: NativeCountryDrawing = { context, ink in
            sala(&context, ink, 82)
            sala(&context, ink, 216)
            context.eastAsiaFill(ink.stone, .box(52, 112, 168, 7))
            context.eastAsiaFill(ink.pale, .box(50, 111, 170, 1.6))
            context.water(top: 117.6, from: 22, ink)
            context.ground(ink)
        }

        static func longtail(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 36 + 112 * travel
            var context = context
            context.translateBy(x: 0, y: 2.6)
            context.eastAsiaLine(ink.deep, [(left + 6, 116), (left - 12, 126)], width: 1.1)
            context.eastAsiaFill(ink.deep, .box(left + 1, 113, 6, 4))
            for post in [12.0, 22, 32, 40] { context.eastAsiaFill(ink.deep, .box(left + post, 108, 1, 11)) }
            context.eastAsiaFill(
                ink.accent, .polygon([(left + 9, 109), (left + 12, 106), (left + 41, 106), (left + 44, 109)]))
            context.eastAsiaFill(
                ink.roof,
                .polygon([
                    (left - 2, 117.6), (left + 44, 118.4), (left + 54, 115), (left + 61, 107), (left + 62.6, 107.6),
                    (left + 57, 118), (left + 48, 126), (left + 4, 126),
                ]))
            context.eastAsiaFill(
                ink.pale, .polygon([(left - 0.6, 120), (left + 46, 120.6), (left + 45, 121.8), (left, 121.2)]))
            context.eastAsiaLine(ink.leaf, [(left + 59.4, 110.6), (left + 58, 116)], width: 1.6)
            context.eastAsiaLine(ink.accent, [(left + 60.6, 110), (left + 60.6, 114.6)], width: 1.6)
        }

        private static func prang(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, _ size: CGSize
        ) {
            let profile = foot.eastAsiaProfile(
                [
                    (0.04, 0.84), (0.13, 0.82), (0.2, 0.74), (0.25, 0.62), (0.28, 0.46), (0.3, 0.34), (0.38, 0.33),
                    (0.38, 0.24), (0.46, 0.23), (0.5, 0.0),
                ], width: size.width, height: size.height)
            context.eastAsiaFill(ink.pale, .eastAsiaTurned(foot.x, profile))
            context.eastAsiaFill(ink.stone, .eastAsiaShade(foot.x, profile, from: 0.3))
            for (share, half) in [
                (0.74, 0.2), (0.66, 0.24), (0.58, 0.262), (0.5, 0.276), (0.42, 0.29), (0.33, 0.38), (0.23, 0.46),
            ] {
                context.eastAsiaFill(
                    ink.mid,
                    .box(
                        foot.x - half * size.width, foot.y - share * size.height, half * 2 * size.width,
                        max(size.height * 0.018, 0.8)))
            }
            context.eastAsiaFill(
                ink.deep,
                .eastAsiaArch(
                    foot.x - size.width * 0.09, foot.y - size.height * 0.21, size.width * 0.18, size.height * 0.16))
            context.eastAsiaFill(
                ink.accent, .box(foot.x - 0.6, foot.y - size.height, 1.2, size.height * 0.18),
                .polygon([
                    (foot.x - 0.5, foot.y - size.height * 0.85), (foot.x - 3, foot.y - size.height * 0.9),
                    (foot.x - 2.6, foot.y - size.height * 0.98), (foot.x - 1.6, foot.y - size.height * 0.92),
                    (foot.x, foot.y - size.height * 0.89), (foot.x + 1.6, foot.y - size.height * 0.92),
                    (foot.x + 2.6, foot.y - size.height * 0.98), (foot.x + 3, foot.y - size.height * 0.9),
                    (foot.x + 0.5, foot.y - size.height * 0.85),
                ]))
        }

        private static func sala(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ center: Double) {
            for post in 0..<4 { context.eastAsiaFill(ink.pale, .box(center - 11 + Double(post) * 6.8, 103, 1.8, 13)) }
            context.eastAsiaFill(ink.leaf, .eastAsiaRoof(center, 105, height: 9, eave: 17, ridge: 8))
            context.eastAsiaFill(ink.accent, .eastAsiaRoof(center, 102.6, height: 8, eave: 12, ridge: 6))
            context.eastAsiaFill(ink.roof, .eastAsiaRoof(center, 97, height: 7, eave: 9, ridge: 3))
        }
    }

    enum NativeCambodiaScene {
        static let palms: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.leaf.mix(with: ink.deep, by: 0.35),
                .eastAsiaLand([(46, 104), (60, 92), (84, 86), (110, 80), (150, 76), (190, 80), (220, 78)], floor: 106))
            for (center, height) in [(62.0, 46.0), (76.0, 36.0)] {
                sugarPalm(&context, ink, CGPoint(x: center, y: 103), height)
            }
        }

        static let temple: NativeCountryDrawing = { context, ink in
            for (center, base, height) in [
                (114.0, 82.0, 30.0), (186.0, 82.0, 30.0), (131.0, 76.0, 36.0), (169.0, 76.0, 36.0),
            ] {
                tower(&context, ink, CGPoint(x: center, y: base), height)
            }
            tower(&context, ink, CGPoint(x: 150, y: 70), 54)
            for (left, top, width) in [(122.0, 70.0, 56.0), (106.0, 79.0, 88.0), (84.0, 90.0, 132.0)] {
                let height = top > 85 ? 13.0 : 11.0
                context.eastAsiaFill(ink.pale, .box(left, top, width, height))
                context.eastAsiaFill(ink.stone, .box(left + width * 0.62, top, width * 0.38, height))
                context.eastAsiaFill(
                    ink.mid,
                    .polygon([
                        (left - 2, top + 1), (left + 2, top - 3), (left + width - 2, top - 3),
                        (left + width + 2, top + 1),
                    ]))
                for bay in 0..<Int(width / 4.4) {
                    context.eastAsiaFill(ink.ridge, .box(left + 1.6 + Double(bay) * 4.4, top + 3.4, 2, height - 6))
                }
            }
            for center in [96.0, 150, 204] {
                context.eastAsiaFill(ink.pale, .box(center - 7, 84, 14, 19))
                context.eastAsiaFill(ink.mid, .polygon([(center - 9, 85), (center, 76), (center + 9, 85)]))
                context.eastAsiaFill(ink.deep, .box(center - 2.4, 91, 4.8, 12))
            }
            context.eastAsiaFill(ink.haze, .box(78, 102, 142, 3))
        }

        static let moat: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(ink.mid, .polygon([(30, 132), (42, 105), (220, 105), (220, 132)]))
            for (center, height) in [(150.0, 16.0), (131.0, 11.0), (169.0, 11.0), (114.0, 8.0), (186.0, 8.0)] {
                context.eastAsiaFill(
                    ink.slope,
                    .polygon([
                        (center - 6, 105), (center + 6, 105), (center + 3, 105 + height * 0.7), (center, 105 + height),
                        (center - 3, 105 + height * 0.7),
                    ]))
            }
            context.eastAsiaFill(ink.slope, .box(86, 105, 130, 2.6))
            for (center, drop) in [(62.0, 110.0), (80.0, 114.0), (98.0, 110.6), (204.0, 113.0)] {
                context.eastAsiaFill(ink.leaf, .eastAsiaOval(center, drop, 12, 3))
                context.eastAsiaFill(
                    ink.roof.mix(with: ink.pale, by: 0.4),
                    .polygon([
                        (center - 3.4, drop - 4), (center - 1.4, drop - 3), (center, drop - 6),
                        (center + 1.4, drop - 3), (center + 3.4, drop - 4), (center + 1.6, drop - 0.4),
                        (center - 1.6, drop - 0.4),
                    ]))
            }
            context.eastAsiaFill(
                ink.leaf.mix(with: ink.deep, by: 0.35),
                .eastAsiaLand([(14, 132), (50, 123), (120, 121), (180, 122), (220, 119)]))
            context.ground(ink)
        }

        static func cart(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 36 + 100 * travel, swing = 2.4 * sin(travel * 47)
            NativeEastAsiaAnimals.ox(&context, ink, CGPoint(x: left + 47, y: 129), swing)
            context.eastAsiaLine(
                ink.roof, [(left + 4, 120), (left + 36, 119), (left + 50, 115), (left + 56, 109)], width: 1.6)
            context.eastAsiaFill(
                ink.accent, .polygon([(left, 113), (left + 30, 113), (left + 27, 120), (left + 3, 120)]))
            context.eastAsiaFill(ink.roof, .box(left - 1, 112, 32, 1.6))
            for post in 0..<6 { context.eastAsiaFill(ink.roof, .box(left + 3.4 + Double(post) * 4.6, 113, 1, 6.6)) }
            NativeEastAsiaAnimals.wheel(&context, ink, CGPoint(x: left + 15, y: 121.4), 7.6, travel * 13)
        }

        private static func sugarPalm(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, _ height: Double
        ) {
            let crown = CGPoint(x: foot.x, y: foot.y - height)
            context.eastAsiaFill(
                ink.deep,
                .polygon([
                    (foot.x - 1.4, foot.y), (foot.x - 0.8, crown.y), (foot.x + 0.8, crown.y), (foot.x + 1.4, foot.y),
                ]))
            for index in 0..<11 {
                let angle = Double(index) / 11 * 2 * .pi, reach = 9.4
                let tip = CGPoint(x: crown.x + reach * cos(angle), y: crown.y + reach * sin(angle))
                context.eastAsiaFill(
                    ink.leaf,
                    .polygon([
                        (Double(crown.x), Double(crown.y)), (tip.x - 2.6 * sin(angle), tip.y + 2.6 * cos(angle)),
                        (tip.x + 1.4 * cos(angle), tip.y + 1.4 * sin(angle)),
                        (tip.x + 2.6 * sin(angle), tip.y - 2.6 * cos(angle)),
                    ]))
            }
        }

        private static func tower(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, _ height: Double
        ) {
            let width = height * 0.36 + 3
            let profile = foot.eastAsiaProfile(
                [
                    (0.02, 1.0), (0.1, 0.92), (0.2, 0.82), (0.3, 0.68), (0.38, 0.54), (0.43, 0.4), (0.44, 0.28),
                    (0.5, 0.26),
                    (0.5, 0.0),
                ], width: width, height: height)
            context.eastAsiaFill(ink.pale, .eastAsiaTurned(foot.x, profile))
            context.eastAsiaFill(ink.stone, .eastAsiaShade(foot.x, profile, from: 0.24))
            for (share, half) in [(0.84, 0.21), (0.72, 0.3), (0.58, 0.39), (0.43, 0.46), (0.27, 0.54)] {
                context.eastAsiaFill(
                    ink.mid,
                    .box(foot.x - half * width, foot.y - share * height, half * 2 * width, max(height * 0.03, 0.9)))
            }
        }
    }
#endif
