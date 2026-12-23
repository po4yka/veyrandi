#if os(iOS)
    import SwiftUI

    enum NativeMacaoScene {
        static let hill: NativeCountryDrawing = { context, ink in

            context.eastAsiaFill(
                ink.eastAsiaGrove,
                .eastAsiaLand([(40, 132), (66, 114), (92, 98), (116, 86), (136, 75), (160, 73.4), (190, 74), (220, 78)])
            )
            for (center, base, height) in [(100.0, 104.0, 30.0), (116.0, 98.0, 38.0), (206.0, 98.0, 44.0)] {
                context.eastAsiaCrown(center, base: base, height: height, ink)
            }
        }

        static let facade: NativeCountryDrawing = { context, ink in
            let tiers: [(CGRect, [Double])] = [
                (CGRect(x: 126, y: 74, width: 68, height: 20), [6.4, 10.4, 15, 24, 31.6]),
                (CGRect(x: 126, y: 57, width: 68, height: 17), [6.4, 10.4, 15, 24, 31.6]),
                (CGRect(x: 137, y: 43, width: 46, height: 14), [5.4, 11.6, 20.4]),
                (CGRect(x: 146.4, y: 32, width: 27.2, height: 11), [4.8, 11.2]),
            ]
            var front = Path()
            for tier in tiers { front.addPath(Path(tier.0)) }
            for opening: Path in [
                .eastAsiaArch(155.6, 77.4, 8.8, 16.6), .eastAsiaArch(176.2, 79.6, 6.6, 14.4),
                .eastAsiaArch(137.2, 79.6, 6.6, 14.4), .eastAsiaArch(156.4, 60, 7.2, 12.6),
                .eastAsiaArch(176.6, 61, 5.8, 11), .eastAsiaArch(137.6, 61, 5.8, 11),
            ] { front.addPath(opening) }
            context.fill(front, with: .color(ink.pale), style: FillStyle(eoFill: true))
            for side in [-1.0, 1.0] { scrolls(&context, ink, side) }
            niches(&context, ink)
            for (frame, offsets) in tiers {
                let top = Double(frame.minY), height = Double(frame.height), half = Double(frame.width) / 2
                for offset in offsets {
                    for side in [-1.0, 1.0] {
                        let place = 160 + side * offset
                        context.eastAsiaFill(ink.stone, .box(place - 0.9, top, 1.8, height))
                        context.eastAsiaFill(
                            ink.eastAsiaDusk, .box(place - 1.4, top + 1.4, 2.8, 1),
                            .box(place - 1.4, top + height - 1.4, 2.8, 1.4))
                    }
                }
                context.eastAsiaFill(ink.haze, .box(158.4 - half, top - 1.6, half * 2 + 3.2, 2))
                context.eastAsiaFill(ink.eastAsiaDusk, .box(159.2 - half, top + 0.4, half * 2 + 1.6, 0.8))
            }
            pediment(&context, ink)
        }

        private static func niches(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            for side in [-1.0, 1.0] {
                for (top, height) in [(80.0, 9.0), (61.0, 8.0)] {
                    context.eastAsiaFill(
                        ink.mid, .eastAsiaArch(160 + side * 12.7 - 1.4, top, 2.8, height),
                        .eastAsiaArch(160 + side * 27.8 - 1.8, top, 3.6, height))
                }
                context.disc(CGPoint(x: 160 + side * 8.5, y: 50), 1.6, ink.eastAsiaDusk)
                context.eastAsiaFill(
                    ink.eastAsiaDusk,
                    .polygon([
                        (160 + side * 16, 46.6), (160 + side * 18, 50), (160 + side * 16, 53.4), (160 + side * 14, 50),
                    ]))
                context.eastAsiaFill(ink.eastAsiaDusk, .box(160 + side * 8 - 1.4, 35.6, 2.8, 4.6))
            }
            context.eastAsiaFill(ink.ridge, .eastAsiaArch(157, 45.4, 6, 10.4), .eastAsiaArch(157.6, 34.4, 4.8, 7.6))
        }

        private static func scrolls(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ side: Double) {
            context.eastAsiaFill(
                side < 0 ? ink.pale : ink.stone,
                .polygon([
                    (160 + side * 22, 57), (160 + side * 22, 44), (160 + side * 24.4, 48), (160 + side * 28, 50.4),
                    (160 + side * 29.6, 53), (160 + side * 29.6, 57),
                ]),
                .polygon([
                    (160 + side * 13, 43), (160 + side * 13, 33), (160 + side * 14.6, 36.4), (160 + side * 17.4, 38),
                    (160 + side * 18.6, 40), (160 + side * 18.6, 43),
                ]))
            for (offset, base, height) in [(32.2, 56.0, 13.0), (21.2, 42.0, 11.0)] {
                let center = 160 + side * offset
                context.eastAsiaFill(
                    ink.haze, .box(center - 1.8, base - 2.4, 3.6, 2.4),
                    .polygon([(center - 1.3, base - 2.4), (center, base - height), (center + 1.3, base - 2.4)]))
                context.disc(CGPoint(x: center, y: base - height), 1, ink.stone)
            }
        }

        private static func pediment(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            context.eastAsiaFill(ink.haze, .polygon([(143.6, 31), (160, 20), (176.4, 31)]))
            context.eastAsiaFill(ink.pale, .polygon([(149, 29.8), (160, 22.6), (171, 29.8)]))
            context.disc(CGPoint(x: 160, y: 27), 1.6, ink.accent)
            context.eastAsiaFill(
                ink.haze, .box(159.3, 11, 1.4, 10), .box(156.9, 13.4, 6.2, 1.4), .box(157.8, 19.4, 4.4, 1.8))
        }
    }

    extension NativeMacaoScene {
        static let harbor: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(ink.haze, .polygon([(124, 94), (196, 94), (208, 113), (112, 113)]))
            for step in 0..<7 {
                let share = Double(step) / 7, half = 37 + 11 * share
                context.eastAsiaFill(ink.eastAsiaDusk, .box(160 - half, 95.6 + 18 * share, half * 2, 1))
            }
            for side in [-1.0, 1.0] {
                context.eastAsiaFill(
                    ink.leaf,
                    .polygon([
                        (160 + side * 12, 97), (160 + side * 20, 97), (160 + side * 24, 111), (160 + side * 14, 111),
                    ]))
                for (reach, down) in [(15.0, 100.0), (18.6, 103.0), (17.0, 107.0), (21.0, 109.0)] {
                    context.disc(CGPoint(x: 160 + side * reach, y: down), 1.2, ink.roof.mix(with: ink.pale, by: 0.3))
                }
            }
            house(&context, ink, CGRect(x: 86, y: 86, width: 30, height: 27), ink.accent)
            house(&context, ink, CGRect(x: 58, y: 93, width: 28, height: 20), ink.leaf)
            house(&context, ink, CGRect(x: 204, y: 86, width: 30, height: 27), ink.roof)
            context.eastAsiaFill(ink.pale, .polygon([(48, 118), (54, 112), (220, 112), (220, 118)]))
            for wave in 0..<14 {
                let left = 56 + Double(wave) * 12
                context.eastAsiaFill(
                    ink.ridge,
                    .eastAsiaSoft([
                        (left, 113.4), (left + 5, 113), (left + 8, 115), (left + 13, 116.8), (left + 7, 117.2),
                        (left + 4, 115.4),
                    ]))
            }
            context.eastAsiaFill(ink.eastAsiaDusk, .polygon([(44, 121.4), (48, 117.6), (220, 117.6), (220, 121.4)]))
            context.water(top: 120, from: 24, ink)
            context.ground(ink)
        }

        private static func house(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect, _ tint: Color
        ) {
            let left = Double(frame.minX), top = Double(frame.minY), width = Double(frame.width),
                floor = Double(frame.maxY)
            let wall = ink.pale.mix(with: tint, by: 0.46)
            context.eastAsiaFill(wall, Path(frame))
            context.eastAsiaFill(wall.mix(with: ink.mid, by: 0.34), .box(left + width - 5, top, 5, floor - top))
            context.eastAsiaFill(
                ink.roof,
                .polygon([(left - 2, top), (left + 4, top - 7), (left + width - 4, top - 7), (left + width + 2, top)]))
            context.eastAsiaFill(
                ink.pale, .box(left - 1.6, top - 0.6, width + 3.2, 1.8), .box(left, floor - 12, width, 1.4))
            for bay in 0..<3 {
                let place = left + 3 + Double(bay) * (width - 5) / 3
                context.eastAsiaFill(ink.pale, .eastAsiaArch(place - 0.9, floor - 10.2, 7.6, 10.2))
                context.eastAsiaFill(ink.ridge, .eastAsiaArch(place, floor - 9.2, 5.8, 9.2))
                guard frame.height > 24 else { continue }
                context.eastAsiaFill(ink.pale, .eastAsiaArch(place - 0.6, top + 3.4, 7, 10))
                context.eastAsiaFill(ink.leaf, .box(place + 0.2, top + 6, 2.2, 7), .box(place + 3.4, top + 6, 2.2, 7))
                context.eastAsiaFill(ink.ridge, .box(place + 2.4, top + 6, 1, 7))
            }
        }

        static func sampan(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let sway = sin(travel * 30), mat = ink.accent.mix(with: ink.pale, by: 0.24)
            var local = context
            local.translateBy(x: 40 + 108 * travel, y: 0.5 * sin(travel * 18))
            local.eastAsiaRipples([(-18, 125.4, 14), (-26, 127.4, 18), (6, 128, 28)], ink.pale)
            local.eastAsiaLine(ink.deep, [(5, 111.4), (-3 - 2.6 * sway, 119), (-9 - 4 * sway, 126)], width: 1.3)
            local.eastAsiaLine(ink.pale, [(-6 - 3.4 * sway, 122.6), (-9 - 4 * sway, 126)], width: 2)
            local.eastAsiaFill(ink.deep, .eastAsiaArch(11, 105.6, 18, 14))
            local.eastAsiaFill(
                mat, .eastAsiaSoft([(7, 120), (7, 106), (14, 102.4), (26, 102.4), (33, 106), (33, 120)]))
            for rib in [11.4, 17, 22.6, 28.2] {
                local.eastAsiaFill(ink.accent.mix(with: ink.deep, by: 0.3), .box(rib, 103.8, 1, 15))
            }
            local.eastAsiaFill(ink.accent.mix(with: ink.deep, by: 0.3), .box(8.6, 110.6, 23, 0.9))
            local.eastAsiaFill(
                ink.roof,
                .eastAsiaSoft([
                    (-2, 111), (2, 113), (10, 117.4), (30, 117.6), (38, 114.6), (47, 110.6), (43, 119), (36, 126.4),
                    (18, 127.4), (5, 126), (-1, 118),
                ]))
            local.eastAsiaLine(ink.accent, [(1, 116), (10, 120), (30, 120.2), (40, 116.6)], width: 1.3)
            local.eastAsiaLine(ink.roof.mix(with: ink.deep, by: 0.4), [(5, 122.8), (18, 124.4), (34, 123.6)], width: 1)
        }
    }
#endif
