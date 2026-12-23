#if os(iOS)
    import SwiftUI

    enum NativeCambodiaScene {
        static let palms: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.eastAsiaGrove,
                .eastAsiaLand([(44, 104), (58, 92), (82, 82), (110, 74), (150, 70), (190, 72), (220, 68)], floor: 106))
            for (center, base, width) in [(92.0, 90.0, 22.0), (112.0, 84.0, 20.0), (212.0, 84.0, 24.0)] {
                context.eastAsiaShrub(center, base: base, width: width, ink)
            }
        }

        static let temple: NativeCountryDrawing = { context, ink in
            for center in [134.0, 166.0] { tower(&context, ink, CGPoint(x: center, y: 72), 33) }
            for center in [117.0, 183.0] { tower(&context, ink, CGPoint(x: center, y: 76), 43) }
            tower(&context, ink, CGPoint(x: 150, y: 70), 60)
            gallery(&context, ink, CGRect(x: 124, y: 67, width: 52, height: 10), bays: 9)
            gallery(&context, ink, CGRect(x: 103, y: 76, width: 94, height: 10), bays: 17)
            gallery(&context, ink, CGRect(x: 77, y: 87, width: 146, height: 13), bays: 27)
            for center in [84.0, 216.0] { gate(&context, ink, center, 13) }
            gate(&context, ink, 150, 18)
            context.eastAsiaFill(ink.haze, .box(72, 99, 148, 3), .box(68, 102, 152, 2.6))
            context.eastAsiaFill(ink.eastAsiaDusk, .box(72, 101.4, 148, 0.8))
            for (center, height) in [(55.0, 44.0), (71.0, 31.0)] {
                sugarPalm(&context, ink, CGPoint(x: center, y: 106), height)
            }
        }

        private static func gallery(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect, bays: Int
        ) {
            let left = Double(frame.minX), top = Double(frame.minY), width = Double(frame.width)
            context.eastAsiaFill(ink.pale, Path(frame))
            context.eastAsiaFill(ink.stone, .box(left + width * 0.62, top, width * 0.38, frame.height))
            let pitch = (width - 4) / Double(bays)
            for bay in 0..<bays {
                context.eastAsiaFill(
                    ink.ridge,
                    .box(left + 2 + (Double(bay) + 0.26) * pitch, top + 3.6, pitch * 0.48, frame.height - 5.4))
            }
            context.eastAsiaFill(ink.eastAsiaDusk, .box(left, top + frame.height - 1.2, width, 1.2))
            context.eastAsiaFill(
                ink.mid,
                .eastAsiaSoft([
                    (left - 3, top + 2), (left - 1, top - 3.4), (left + 8, top - 4), (left + width - 8, top - 4),
                    (left + width + 1, top - 3.4), (left + width + 3, top + 2), (left + width / 2, top + 2),
                ]))
            context.eastAsiaFill(ink.slope, .box(left + 3, top - 3.2, width - 6, 0.9))
        }

        private static func gate(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ center: Double, _ width: Double
        ) {
            let half = width / 2
            for (share, top) in [(1.0, 84.0), (0.72, 78.6), (0.46, 74.0)] where width > 15 || share > 0.7 {
                let reach = half * share
                context.eastAsiaFill(ink.pale, .box(center - reach, top + 2, reach * 2, 100 - top - 2))
                context.eastAsiaFill(ink.stone, .box(center + reach * 0.4, top + 2, reach * 0.6, 100 - top - 2))
                context.eastAsiaFill(
                    ink.mid,
                    .polygon([
                        (center - reach - 1.4, top + 3.2), (center - reach * 0.5, top - 1.4), (center, top - 4),
                        (center + reach * 0.5, top - 1.4), (center + reach + 1.4, top + 3.2),
                    ]))
                context.eastAsiaFill(
                    ink.haze,
                    .polygon([
                        (center - reach * 0.6, top + 2.4), (center, top - 1.8), (center + reach * 0.6, top + 2.4),
                    ]))
            }
            context.eastAsiaFill(ink.deep, .box(center - 2.2, 90, 4.4, 10))
            context.eastAsiaFill(ink.haze, .box(center - 3.4, 89, 6.8, 1.3))
        }

        private static func tower(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, _ height: Double
        ) {
            let width = height * 0.32 + 3.6
            var floor = Double(foot.y)
            for (half, share) in [
                (0.5, 0.2), (0.52, 0.13), (0.5, 0.12), (0.455, 0.11), (0.39, 0.1), (0.31, 0.09), (0.225, 0.08),
                (0.14, 0.07),
            ] {
                let rise = height * share, top = floor - rise, reach = width * half
                context.eastAsiaFill(
                    ink.pale,
                    .polygon([
                        (foot.x - reach * 0.9, floor), (foot.x - reach, top + rise * 0.3), (foot.x - reach * 0.86, top),
                        (foot.x + reach * 0.86, top), (foot.x + reach, top + rise * 0.3), (foot.x + reach * 0.9, floor),
                    ]))
                context.eastAsiaFill(
                    ink.stone,
                    .polygon([
                        (foot.x + reach * 0.24, top), (foot.x + reach * 0.86, top), (foot.x + reach, top + rise * 0.3),
                        (foot.x + reach * 0.9, floor), (foot.x + reach * 0.24, floor),
                    ]))
                context.eastAsiaFill(
                    ink.mid,
                    .box(foot.x - reach * 0.94, floor - max(rise * 0.2, 0.9), reach * 1.88, max(rise * 0.2, 0.9)))
                floor = top
            }
            context.eastAsiaFill(
                ink.pale,
                .eastAsiaTurned(
                    foot.x,
                    [(0.4, foot.y - height), (width * 0.05, foot.y - height * 0.96), (width * 0.1, floor)]))
            context.eastAsiaFill(
                ink.haze,
                .polygon([
                    (foot.x - width * 0.26, foot.y), (foot.x - width * 0.26, foot.y - height * 0.13),
                    (foot.x, foot.y - height * 0.24), (foot.x + width * 0.26, foot.y - height * 0.13),
                    (foot.x + width * 0.26, foot.y),
                ]))
            context.eastAsiaFill(
                ink.ridge, .box(foot.x - width * 0.09, foot.y - height * 0.13, width * 0.18, height * 0.13))
        }
    }

    extension NativeCambodiaScene {
        private static func sugarPalm(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, _ height: Double
        ) {
            let crown = CGPoint(x: foot.x, y: foot.y - height), reach = height * 0.24
            context.eastAsiaFill(
                ink.deep,
                .polygon([
                    (foot.x - 1.6, foot.y), (foot.x - 0.9, crown.y), (foot.x + 0.9, crown.y), (foot.x + 1.6, foot.y),
                ]))
            context.eastAsiaFill(
                ink.eastAsiaDusk,
                .polygon([(crown.x - 1.6, crown.y + 2), (crown.x + 1.6, crown.y + 2), (crown.x, crown.y + reach)]))
            context.disc(crown, reach * 0.62, ink.eastAsiaGrove)
            for index in 0..<9 {
                let angle = -Double.pi * (1.16 - Double(index) * 0.165), near = reach * 0.32
                let root = CGPoint(x: crown.x + near * cos(angle), y: crown.y + near * sin(angle))
                var fan = Path()
                fan.move(to: root)
                for spike in 0..<7 {
                    let turn = angle + (Double(spike) - 3) * 0.24, length = spike % 2 == 0 ? reach : reach * 0.76
                    fan.addLine(to: CGPoint(x: root.x + length * cos(turn) * 0.8, y: root.y + length * sin(turn) * 0.8))
                }
                fan.closeSubpath()
                context.eastAsiaFill(index % 2 == 0 ? ink.leaf : ink.eastAsiaGrove, fan)
            }
        }

        static let moat: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(ink.eastAsiaGrove, .polygon([(44, 107), (50, 104), (220, 104), (220, 107)]))
            context.eastAsiaFill(ink.mid, .polygon([(30, 132), (42, 106), (220, 106), (220, 132)]))
            for (center, height, half) in [
                (150.0, 17.0, 7.0), (117.0, 12.0, 5.6), (183.0, 12.0, 5.6), (134.0, 9.0, 4.4), (166.0, 9.0, 4.4),
            ] {
                context.eastAsiaFill(
                    ink.slope,
                    .polygon([
                        (center - half, 106), (center + half, 106), (center + half * 0.94, 106 + height * 0.36),
                        (center + half * 0.5, 106 + height * 0.8), (center, 107 + height),
                        (center - half * 0.5, 106 + height * 0.8), (center - half * 0.94, 106 + height * 0.36),
                    ]))
            }
            context.eastAsiaFill(ink.slope, .box(80, 106, 140, 2.4))
            context.eastAsiaRipples(
                [(106, 110.4, 90), (112, 113.6, 78), (140, 117, 20), (60, 118, 14), (196, 117, 14)], ink.mid)
            for (center, drop) in [(56.0, 111.0), (78.0, 114.0), (98.0, 112.0), (205.0, 113.0)] {
                lotus(&context, ink, center, drop)
            }
            context.eastAsiaFill(
                ink.eastAsiaGrove, .eastAsiaLand([(14, 132), (50, 122.6), (120, 120.6), (180, 121.6), (220, 119)]))
            context.eastAsiaFill(
                ink.accent.mix(with: ink.pale, by: 0.5),
                .eastAsiaLand([(26, 132), (60, 127), (130, 125.6), (220, 125)]))
            context.ground(ink)
        }

        private static func lotus(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ center: Double, _ drop: Double
        ) {
            let petal = ink.roof.mix(with: ink.pale, by: 0.4)
            context.eastAsiaFill(ink.leaf, .eastAsiaOval(center, drop, 12, 3))
            context.eastAsiaFill(
                petal,
                .polygon([
                    (center - 3.8, drop - 3.6), (center, drop - 2), (center + 3.8, drop - 3.6),
                    (center + 1.8, drop - 0.4),
                    (center - 1.8, drop - 0.4),
                ]))
            context.eastAsiaFill(
                ink.pale, .polygon([(center - 1.8, drop - 1), (center, drop - 6.2), (center + 1.8, drop - 1)]))
        }

        static func cart(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let distance = 94 * travel, left = 38 + distance
            NativeEastAsiaAnimals.ox(&context, ink, CGPoint(x: left + 57, y: 126.6), distance + 4, far: true)
            var local = context
            local.translateBy(x: left, y: 0)
            local.eastAsiaFill(
                ink.accent.mix(with: ink.pale, by: 0.4),
                .eastAsiaSoft([(-2, 112.8), (1, 106), (10, 102.4), (21, 102.8), (29, 106.4), (33, 112.8)]))
            for (from, down) in [(5.0, 106.6), (12.0, 104.6), (19.0, 106.6), (25.0, 108.4), (9.0, 109.0)] {
                local.eastAsiaLine(ink.accent, [(from, down), (from + 4, down + 2)], width: 0.9)
            }
            local.eastAsiaFill(ink.accent, .polygon([(-1, 113), (32, 113), (29, 120.4), (2, 120.4)]))
            local.eastAsiaFill(ink.roof, .box(-2, 111.8, 35, 1.8), .box(1, 119.6, 29, 1.4))
            for post in 0..<6 { local.eastAsiaFill(ink.roof, .box(2.6 + Double(post) * 5, 113, 1, 7)) }
            NativeEastAsiaAnimals.wheel(&local, ink, CGPoint(x: 15, y: 121), 8.6, distance / 8.6)
            NativeEastAsiaAnimals.ox(&context, ink, CGPoint(x: left + 50, y: 129.4), distance, far: false)
            local.eastAsiaLine(
                ink.roof, [(24, 119.4), (46, 117.4), (56, 112), (59.6, 106), (58.6, 101.6)], width: 1.5)
            local.eastAsiaLine(ink.deep, [(55.6, 108), (60.6, 107)], width: 1.8)
        }
    }
#endif
