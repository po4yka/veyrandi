#if os(iOS)
    import SwiftUI

    enum NativeMacaoScene {
        static let hill: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.leaf.mix(with: ink.deep, by: 0.35),
                .eastAsiaLand([(40, 132), (66, 116), (92, 98), (116, 88), (160, 84), (196, 80), (220, 84)]))
            for (center, base, height) in [(104.0, 98.0, 24.0), (118.0, 94.0, 30.0), (203.0, 92.0, 34.0)] {
                context.tree(center, base: base, height: height, ink)
            }
        }

        static let facade: NativeCountryDrawing = { context, ink in
            var front = Path()
            for tier: Path in [
                .box(129, 68, 62, 18), .box(129, 50, 62, 18), .box(141, 36, 38, 14), .box(149, 25, 22, 11),
            ] {
                front.addPath(tier)
            }
            for opening: Path in [
                .eastAsiaArch(155.4, 71, 9.2, 15), .eastAsiaArch(138.4, 73, 6.4, 13), .eastAsiaArch(175.2, 73, 6.4, 13),
                .eastAsiaArch(157, 54, 6, 11), .eastAsiaArch(139, 54, 5.4, 11), .eastAsiaArch(175.6, 54, 5.4, 11),
            ] { front.addPath(opening) }
            context.fill(front, with: .color(ink.pale), style: FillStyle(eoFill: true))
            context.eastAsiaFill(
                ink.pale, .polygon([(147, 25), (160, 14), (173, 25)]), .box(159.3, 6, 1.4, 9),
                .box(156.8, 8.2, 6.4, 1.4), .polygon([(129, 50), (133, 47), (137, 41), (141, 38), (141, 50)]),
                .polygon([(191, 50), (187, 47), (183, 41), (179, 38), (179, 50)]))
            for center in [131.0, 189.0] {
                context.eastAsiaFill(ink.stone, .polygon([(center - 1.8, 50), (center, 37), (center + 1.8, 50)]))
            }
            let columns: [([Double], Double, Double)] = [
                ([7, 13.4, 23.6, 29], 68, 18), ([5.6, 13.4, 23.6, 29], 50, 18), ([6, 11, 16.6], 36, 14),
                ([4.6, 9], 25, 11),
            ]
            for (offsets, top, height) in columns {
                for offset in offsets {
                    context.eastAsiaFill(
                        ink.stone, .box(159.2 - offset, top, 1.6, height), .box(159.2 + offset, top, 1.6, height))
                }
            }
            for (half, top) in [(33.0, 66.8), (33, 49), (21, 34.8), (13, 24)] {
                context.eastAsiaFill(ink.stone, .box(160 - half, top, half * 2, 1.9))
            }
            context.eastAsiaFill(ink.mid, .eastAsiaArch(157.4, 39.4, 5.2, 9), .eastAsiaArch(157.8, 27.4, 4.4, 7))
            context.disc(CGPoint(x: 160, y: 20.4), 1.6, ink.accent)
        }

        static let harbor: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(ink.haze, .polygon([(126, 86), (194, 86), (206, 118), (114, 118)]))
            for step in 0..<9 {
                let share = Double(step) / 9, half = 34 + 12 * share
                context.eastAsiaFill(ink.stone, .box(160 - half, 87.6 + 30 * share, half * 2, 1.3))
            }
            for (left, top, width) in [(62.0, 103.0, 26.0), (88.0, 97.0, 28.0), (204.0, 94.0, 26.0)] {
                house(&context, ink, CGRect(x: left, y: top, width: width, height: 118 - top))
            }
            context.eastAsiaFill(ink.ridge, .polygon([(44, 122), (50, 116), (220, 116), (220, 122)]))
            context.eastAsiaFill(ink.stone, .box(50, 115.4, 170, 1.4))
            context.water(top: 119, from: 24, ink)
            context.ground(ink)
        }

        static func sampan(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 34 + 122 * travel, sway = 3 * sin(travel * 26)
            context.eastAsiaLine(ink.deep, [(left + 4, 112), (left - 5 - sway, 127)], width: 1.2)
            context.eastAsiaFill(ink.deep, .eastAsiaArch(left + 12, 110, 17, 12))
            context.eastAsiaFill(ink.accent, .eastAsiaOval(left + 19, 113, 21, 9), .box(left + 8.5, 113, 21, 6))
            context.eastAsiaFill(
                ink.accent.mix(with: ink.deep, by: 0.3), .box(left + 12.5, 109.4, 1.2, 9),
                .box(left + 18.4, 108.6, 1.2, 10),
                .box(left + 24.4, 109.4, 1.2, 9))
            context.eastAsiaFill(
                ink.roof,
                .polygon([
                    (left, 115), (left + 6, 118.4), (left + 32, 118.4), (left + 40, 113.6), (left + 34, 126),
                    (left + 6, 126),
                ]))
            context.eastAsiaFill(ink.pale, .box(left + 5, 120, 31, 1))
        }

        private static func house(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect) {
            let wall = ink.pale.mix(with: ink.accent, by: 0.4)
            context.fill(Path(frame), with: .color(wall))
            context.hip(frame, height: 6, ink.roof)
            context.eastAsiaFill(ink.pale, .box(frame.minX - 1, frame.minY, frame.width + 2, 1.4))
            context.arches(
                CGRect(x: frame.minX + 1, y: frame.maxY - 10, width: frame.width - 2, height: 10), count: 4, ink.pale)
            context.arches(
                CGRect(x: frame.minX + 1.4, y: frame.maxY - 8.6, width: frame.width - 2.8, height: 8.6), count: 4,
                ink.ridge)
            if frame.height > 18 {
                context.windows(
                    CGRect(x: frame.minX + 1, y: frame.minY + 2, width: frame.width - 2, height: 8), columns: 4,
                    rows: 1, ink.leaf)
            }
        }
    }

    enum NativeTaiwanScene {
        static let coast: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.slope,
                .eastAsiaLand([(44, 116), (62, 98), (78, 66), (86, 60), (96, 72), (118, 96), (150, 116)], floor: 118))
            context.eastAsiaFill(
                ink.mid.mix(with: ink.pale, by: 0.2),
                .polygon([(87, 63), (96, 74), (118, 98), (150, 116), (92, 116), (96, 98), (88, 84)]))
            context.eastAsiaFill(ink.mid, .polygon([(20, 132), (32, 108), (220, 108), (220, 132)]))
            for (left, top, width) in [(44.0, 113.0, 14.0), (66.0, 118.0, 18.0), (38.0, 123.0, 12.0)] {
                context.eastAsiaFill(ink.pale, .box(left, top, width, 0.9))
            }
        }

        static let hillside: NativeCountryDrawing = { context, ink in
            let shade = ink.leaf.mix(with: ink.deep, by: 0.35)
            context.eastAsiaFill(
                shade, .eastAsiaLand([(74, 132), (98, 116), (118, 92), (140, 62), (170, 36), (200, 26), (220, 24)]))
            context.eastAsiaFill(
                ink.leaf, .eastAsiaLand([(128, 132), (140, 84), (160, 58), (186, 46), (220, 42)]))
            for (left, top) in [(156.0, 44.0), (174.0, 34.0), (196.0, 28.0)] {
                context.wall(CGRect(x: left, y: top, width: 14, height: 14), ink)
                context.hip(CGRect(x: left, y: top, width: 14, height: 10), height: 4, ink.roof)
                context.windows(CGRect(x: left, y: top + 2, width: 14, height: 7), columns: 3, rows: 1, ink.ridge)
            }
            house(&context, ink, CGRect(x: 164, y: 58, width: 62, height: 22), bays: 6)
        }

        static let teahouses: NativeCountryDrawing = { context, ink in
            house(&context, ink, CGRect(x: 140, y: 81, width: 88, height: 24), bays: 8)
            for step in 0..<9 {
                let place = Double(step)
                context.eastAsiaFill(
                    step.isMultiple(of: 2) ? ink.pale : ink.stone,
                    .box(92 + place * 3.4, 126 - place * 3.6, 40 - place * 2.4, 3.7))
            }
            context.eastAsiaBush(92, base: 131, width: 26, ink.leaf)
            house(&context, ink, CGRect(x: 122, y: 106, width: 106, height: 26), bays: 10)
            context.ground(ink)
        }

        static func lantern(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let center = 64 + 38 * travel, top = 92 - 74 * travel, sway = 1.6 * sin(travel * 14)
            context.eastAsiaFill(
                ink.accent,
                .eastAsiaOval(center, top + 5, 19, 10),
                .polygon([
                    (center - 9.5, top + 5), (center + 9.5, top + 5), (center + 6 + sway, top + 24),
                    (center - 6 + sway, top + 24),
                ]))
            context.eastAsiaFill(
                ink.accent.mix(with: ink.pale, by: 0.6),
                .polygon([
                    (center - 3.6, top + 4), (center + 3.6, top + 4), (center + 2.4 + sway, top + 24),
                    (center - 2.4 + sway, top + 24),
                ]))
            context.eastAsiaFill(ink.roof, .eastAsiaOval(center + sway, top + 24, 12, 3.2))
            context.eastAsiaFill(ink.pale, .eastAsiaOval(center + sway, top + 24.6, 4, 2.6))
        }

        private static func house(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect, bays: Int
        ) {
            let left = frame.minX, top = frame.minY, width = frame.width, step = (width - 2) / Double(bays)
            context.fill(Path(frame), with: .color(ink.ridge))
            context.eastAsiaFill(ink.accent.mix(with: ink.pale, by: 0.62), .box(left + 2, top + 4, width - 3, 8))
            for bay in 0...bays {
                context.eastAsiaFill(ink.ridge, .box(left + 1 + Double(bay) * step, top + 3, 1.6, 10))
                context.eastAsiaFill(ink.ridge, .box(left + 1 + (Double(bay) + 0.5) * step, top + 3, 0.8, 10))
            }
            context.eastAsiaFill(ink.stone, .box(left - 2, top + 13, width + 4, 1.3))
            context.eastAsiaFill(
                ink.deep,
                .polygon([
                    (left - 6, top + 2.6), (left - 4, top + 0.6), (left + 6, top - 6), (left + width, top - 6),
                    (left + width, top + 2.6),
                ]))
            context.eastAsiaFill(ink.mid, .box(left + 5, top - 7, width - 5, 1.6))
            for bay in 0..<bays {
                let place = left + 3 + Double(bay) * step
                context.eastAsiaFill(ink.roof, .eastAsiaOval(place, top + 6, 4.6, 5))
                context.eastAsiaFill(ink.accent, .box(place - 0.5, top + 8.4, 1, 2.2))
            }
        }
    }
#endif
