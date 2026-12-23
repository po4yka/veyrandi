#if os(iOS)
    import SwiftUI

    enum NativeNorthKoreaScene {
        static let peaks: NativeCountryDrawing = { context, ink in
            for (center, top, width) in [
                (84.0, 74.0, 24.0), (104.0, 50.0, 28.0), (128.0, 34.0, 30.0), (176.0, 20.0, 34.0), (206.0, 34.0, 32.0),
            ] {
                spire(
                    &context, CGRect(x: center - width / 2, y: top, width: width, height: 132 - top),
                    ink.haze, ink.slope)
            }
        }

        static let cliffs: NativeCountryDrawing = { context, ink in
            let light = ink.slope, dark = ink.mid
            for (center, top, width) in [
                (100.0, 82.0, 30.0), (122.0, 62.0, 30.0), (146.0, 42.0, 30.0), (194.0, 50.0, 34.0), (216.0, 62.0, 30.0),
            ] {
                spire(
                    &context, CGRect(x: center - width / 2, y: top, width: width, height: 132 - top), light, dark)
            }
            context.eastAsiaFill(
                ink.ridge, .polygon([(152, 132), (158, 70), (166, 66), (176, 68), (182, 76), (190, 132)]))
            context.eastAsiaFill(
                ink.pale, .polygon([(167, 68), (173, 68.6), (174, 92), (178, 114), (160, 114), (165, 92)]))
            context.eastAsiaFill(
                ink.stone, .polygon([(171, 68.4), (173, 68.6), (174, 92), (178, 114), (172, 114), (171, 92)]))
            for (center, base, width) in [
                (118.0, 98.0, 20.0), (142.0, 86.0, 18.0), (196.0, 88.0, 20.0), (212.0, 100.0, 24.0),
                (102.0, 112.0, 24.0),
            ] {
                context.eastAsiaBush(center, base: base, width: width, ink.leaf.mix(with: ink.deep, by: 0.35))
            }
        }

        static let pavilion: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.leaf.mix(with: ink.deep, by: 0.35),
                .eastAsiaLand([(34, 132), (54, 120), (84, 112), (116, 112), (140, 120), (156, 126)]))
            context.eastAsiaFill(
                ink.mid, .eastAsiaLand([(136, 132), (150, 116), (170, 111), (196, 114), (220, 122), (220, 126)]))
            context.eastAsiaFill(
                ink.pale, .eastAsiaOval(168, 115, 26, 4.6), .box(178, 122, 16, 0.9), .box(150, 124.4, 14, 0.9))
            context.eastAsiaFill(ink.stone, .polygon([(66, 114), (110, 114), (114, 122), (62, 122)]))
            context.eastAsiaFill(ink.pale, .box(65, 112, 46, 2.4))
            for post in 0..<5 { context.eastAsiaFill(ink.roof, .box(69 + Double(post) * 9, 94, 2.2, 18)) }
            context.eastAsiaFill(ink.roof, .box(68, 106, 40, 1.3), .box(68, 109.4, 40, 1))
            context.eastAsiaFill(ink.leaf.mix(with: ink.pale, by: 0.2), .box(67, 91, 42, 3.6))
            context.eastAsiaFill(ink.ridge, .eastAsiaRoof(88, 93, height: 15, eave: 30, ridge: 11))
            context.eastAsiaFill(ink.pale, .box(76, 77, 24, 1.7))
            for (center, base, height) in [(206.0, 130.0, 38.0), (126.0, 129.0, 26.0), (52.0, 130.0, 22.0)] {
                context.eastAsiaPine(center, base: base, height: height, ink)
            }
            context.ground(ink)
        }

        static func cranes(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (lag, drop, size) in [(0.0, 0.0, 1.0), (31.0, 9.0, 0.84), (37.0, -9.0, 0.74)] {
                let across = 90 + 62 * travel - lag, down = 54 - 28 * travel + drop
                let lift = 9 * size * cos(travel * 18.85 + lag * 0.02)
                context.eastAsiaLine(
                    ink.deep, [(across - 6 * size, down), (across - 17 * size, down + 2 * size)], width: 0.9)
                context.eastAsiaFill(ink.pale, .eastAsiaOval(across, down, 14 * size, 4.8 * size))
                context.eastAsiaLine(
                    ink.deep, [(across + 5 * size, down - 0.6), (across + 13 * size, down - 2.4 * size)],
                    width: 1.7 * size)
                context.eastAsiaLine(
                    ink.stone, [(across + 14 * size, down - 2.6 * size), (across + 19 * size, down - 2 * size)],
                    width: 0.9)
                context.disc(CGPoint(x: across + 13.4 * size, y: down - 2.8 * size), 1.5 * size, ink.roof)
                for (shift, color) in [(-4.0, ink.stone), (0.0, ink.pale)] {
                    let root = across + shift * size, tip = CGPoint(x: root - 5 * size, y: down - lift - 5 * size)
                    context.eastAsiaFill(
                        color,
                        .polygon([(root + 4 * size, down - 1), (tip.x + 3 * size, tip.y), (root - 5 * size, down)]))
                    context.eastAsiaFill(
                        ink.deep,
                        .polygon([
                            (tip.x + 3 * size, tip.y), (tip.x - 5 * size, tip.y - 1 * size),
                            (root - 5 * size, down - lift * 0.4),
                        ]))
                }
            }
        }

        private static func spire(
            _ context: inout GraphicsContext, _ frame: CGRect, _ light: Color, _ dark: Color
        ) {
            let left = frame.minX, top = frame.minY, width = frame.width, reach = min(frame.height, width * 2.4)
            context.eastAsiaFill(
                dark,
                .polygon([
                    (left, 132), (left + width * 0.04, top + reach * 0.8), (left + width * 0.2, top + reach * 0.42),
                    (left + width * 0.3, top + reach * 0.4), (left + width * 0.42, top + reach * 0.1),
                    (left + width * 0.52, top), (left + width * 0.62, top + reach * 0.16),
                    (left + width * 0.7, top + reach * 0.2), (left + width * 0.82, top + reach * 0.5),
                    (left + width * 0.95, top + reach * 0.7), (left + width, 132),
                ]))
            context.eastAsiaFill(
                light,
                .polygon([
                    (left, 132), (left + width * 0.04, top + reach * 0.8), (left + width * 0.2, top + reach * 0.42),
                    (left + width * 0.3, top + reach * 0.4), (left + width * 0.42, top + reach * 0.1),
                    (left + width * 0.52, top), (left + width * 0.48, top + reach * 0.24),
                    (left + width * 0.6, top + reach * 0.42), (left + width * 0.44, top + reach * 0.66),
                    (left + width * 0.52, 132),
                ]))
        }
    }

    enum NativeMongoliaScene {
        static let rock: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.slope,
                .eastAsiaLand([(40, 132), (70, 104), (100, 88), (126, 82), (150, 92), (180, 80), (220, 72)]))
            context.cloud(74, 40, width: 34, ink)
            context.eastAsiaFill(
                ink.stone,
                .eastAsiaLand([(134, 100), (141, 84), (158, 66), (176, 58), (206, 62), (222, 78)], floor: 104))
            context.eastAsiaFill(
                ink.pale,
                .eastAsiaLand([(138, 100), (145, 84), (160, 68), (176, 62), (190, 70), (184, 100)], floor: 104))

            context.eastAsiaFill(ink.pale, .polygon([(139, 58), (156, 55), (178, 64), (172, 84), (145, 86)]))
            for (center, size) in [
                (CGPoint(x: 184, y: 54), CGSize(width: 58, height: 26)),
                (CGPoint(x: 188, y: 41), CGSize(width: 38, height: 20)),
                (CGPoint(x: 144, y: 53), CGSize(width: 25, height: 18)),
            ] {
                context.eastAsiaFill(ink.stone, .eastAsiaOval(center.x, center.y, size.width, size.height))
                context.eastAsiaFill(
                    ink.pale,
                    .eastAsiaOval(
                        center.x - size.width * 0.08, center.y - size.height * 0.1, size.width * 0.8, size.height * 0.76
                    ))
            }
            context.eastAsiaLine(ink.mid, [(156, 64), (172, 60), (190, 63), (208, 60)], width: 1.2)
            context.eastAsiaLine(ink.mid, [(172, 47), (188, 49), (204, 46)], width: 1.2)
            context.eastAsiaLine(ink.mid, [(178, 64), (176, 76), (179, 90)], width: 1.2)
            context.eastAsiaLine(ink.mid, [(133, 55), (141, 57)], width: 1.2)
            context.eastAsiaLine(ink.mid, [(159, 65), (155, 74), (157, 82)], width: 1.2)
        }

        static let steppe: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.leaf.mix(with: ink.deep, by: 0.3),
                .eastAsiaLand([(30, 132), (62, 114), (104, 100), (150, 92), (190, 88), (220, 90)]))
            context.eastAsiaFill(
                ink.leaf, .eastAsiaLand([(20, 132), (60, 124), (110, 114), (160, 110), (220, 104)]))
            ger(&context, ink, CGPoint(x: 92, y: 108), width: 26)
            ger(&context, ink, CGPoint(x: 128, y: 104), width: 23)
        }

        static let camp: NativeCountryDrawing = { context, ink in
            ger(&context, ink, CGPoint(x: 182, y: 130), width: 66)
            for (left, height) in [(72.0, 5.0), (108.0, 4.0), (142.0, 5.0), (218.0, 6.0)] {
                for blade in 0..<3 {
                    context.eastAsiaLine(
                        ink.leaf.mix(with: ink.deep, by: 0.4),
                        [(left, 130), (left - 2 + Double(blade) * 2, 130 - height)], width: 1)
                }
            }
            context.ground(ink)
        }

        static func camel(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let across = 58 + 60 * travel, down = 110.0, swing = 3.4 * sin(travel * 47)
            let wool = ink.accent.mix(with: ink.deep, by: 0.32)
            for (shift, side, color) in [
                (-7.0, 1.0, wool), (7.0, -1.0, wool), (-9.0, -1.0, ink.accent), (9.0, 1.0, ink.accent),
            ] {
                context.eastAsiaLine(
                    color,
                    [
                        (across + shift, down + 3), (across + shift + side * swing * 0.4, down + 10),
                        (across + shift + side * swing, down + 18),
                    ],
                    width: 2.2)
            }
            context.eastAsiaLine(wool, [(across - 12, down - 2), (across - 15, down + 5)], width: 1.3)
            context.eastAsiaFill(
                ink.accent, .eastAsiaOval(across, down, 27, 12),
                .polygon([
                    (across - 11, down - 2), (across - 7.6, down - 13), (across - 4.4, down - 13), (across, down - 3),
                ]),
                .polygon([
                    (across - 1, down - 3), (across + 4, down - 13), (across + 7, down - 13), (across + 11, down - 2),
                ]))
            context.eastAsiaFill(
                wool,
                .polygon([
                    (across - 9, down - 8.4), (across - 7.6, down - 14), (across - 4.4, down - 14),
                    (across - 2.4, down - 8.4),
                ]),
                .polygon([
                    (across + 1.8, down - 8.4), (across + 4, down - 14), (across + 7, down - 14),
                    (across + 8.8, down - 8.4),
                ]))
            context.eastAsiaLine(
                ink.accent,
                [(across + 11, down), (across + 17, down + 1.6), (across + 20, down - 4), (across + 20.6, down - 12)],
                width: 4)
            context.eastAsiaLine(
                wool, [(across + 13, down + 3.4), (across + 18, down + 3.6), (across + 21, down - 1)], width: 1.6)
            context.eastAsiaFill(ink.accent, .eastAsiaOval(across + 23.4, down - 13, 10, 5.4))
            context.eastAsiaFill(wool, .eastAsiaOval(across + 20, down - 15.6, 4.6, 3))
            context.disc(CGPoint(x: across + 23.4, y: down - 14), 0.8, ink.deep)
        }

        private static func ger(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, width: Double
        ) {
            let half = width / 2, wall = width * 0.25, top = foot.y - wall, peak = top - width * 0.2
            context.eastAsiaFill(ink.pale, .box(foot.x - half, top, width, wall))
            context.eastAsiaFill(ink.stone, .box(foot.x + half * 0.42, top, half * 0.58, wall))
            context.eastAsiaFill(
                ink.haze,
                .polygon([
                    (foot.x - half * 1.06, top + 0.6), (foot.x - half * 0.2, peak), (foot.x + half * 0.2, peak),
                    (foot.x + half * 1.06, top + 0.6),
                ]))
            context.eastAsiaFill(
                ink.stone.mix(with: ink.mid, by: 0.2),
                .polygon([
                    (foot.x + half * 0.1, peak), (foot.x + half * 0.2, peak), (foot.x + half * 1.06, top + 0.6),
                    (foot.x + half * 0.5, top + 0.6),
                ]))
            context.eastAsiaLine(
                ink.deep, [(foot.x + half * 0.1, peak), (foot.x + half * 0.1, peak - wall * 0.5)],
                width: max(width * 0.03, 0.9))
            context.eastAsiaFill(ink.roof, .eastAsiaOval(foot.x, peak, half * 0.48, width * 0.05))
            let belt = max(width * 0.022, 0.8)
            context.eastAsiaFill(
                ink.roof, .box(foot.x - half, top + wall * 0.26, width, belt),
                .box(foot.x - half, top + wall * 0.6, width, belt))
            context.eastAsiaFill(ink.roof, .box(foot.x - half * 0.24, top + wall * 0.08, half * 0.48, wall * 0.92))
            context.eastAsiaFill(
                ink.accent, .box(foot.x - half * 0.17, top + wall * 0.2, half * 0.15, wall * 0.8),
                .box(foot.x + half * 0.02, top + wall * 0.2, half * 0.15, wall * 0.8))
        }
    }
#endif
