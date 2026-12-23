#if os(iOS)
    import SwiftUI

    enum NativeMacedoniaScene {
        static let shore: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.peak(
                NativeEasternEuropePeak(apex: (90, 56), left: 34, right: 152, base: 116, snow: 0.12, tint: ink.haze))
            brush.peak(
                NativeEasternEuropePeak(apex: (138, 40), left: 74, right: 214, base: 116, snow: 0.18, tint: ink.haze))
            brush.peak(NativeEasternEuropePeak(apex: (206, 34), left: 134, right: 280, base: 116, snow: 0.16))
            brush.land(
                ink.leaf.mix(with: ink.haze, by: 0.55), [(30, 117), (60, 106), (100, 102), (150, 104), (221, 98)])
            context.water(top: 110, from: 11, ink)
            brush.ripples([(46, 114, 14), (76, 113, 12)])
        }

        private static func roof(_ brush: NativeEasternEuropeBrush) -> Color { brush.dim(brush.ink.roof, 0.34) }

        static let church: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), brick = brush.brick
            cliff(brush)
            for (center, base, tall) in [(196.0, 90.0, 34.0), (205, 89, 43), (215, 88, 37), (112, 96, 20)] {
                brush.spindle(center, base, 7.6, tall)
            }
            brush.block(brick, 119, 64, 18, 24)
            brush.shape(roof(brush), [(116.4, 65), (122, 58), (138, 58), (138, 65)])
            brush.arch(ink.deep, 127, 88, 5.4, 12)
            brush.block(brick, 134, 60, 46, 27)
            brush.shape(roof(brush), [(131, 61), (138, 52), (176, 52), (183, 61)])
            brush.shape(brush.shade(roof(brush)), [(168, 61), (166, 52), (176, 52), (183, 61)])
            brush.drum(brick, (185, 86), 14, 20)
            brush.spire(roof(brush), 185, 66.4, 17, 9)
            brush.block(brick, 145, 60, 22, 27)
            brush.shape(brick, [(145, 61), (156, 49), (167, 61)])
            brush.line(roof(brush), 1.8, [(143, 62), (156, 48.4), (169, 62)])
            for top in [66.0, 71, 76, 81] {
                for (left, wide) in [(119.0, 14.0), (134, 10), (146, 14), (168, 8), (178.4, 9)] {
                    brush.box(brush.sand, left, top, wide, 1.1)
                }
            }
            for (center, base, tall) in [
                (150.6, 84.0, 17.0), (161.4, 84, 17), (139.6, 82, 13), (174.4, 82, 13), (185, 82, 12),
            ] {
                brush.arch(brush.sand, center, base, 5.6, tall)
                brush.arch(ink.deep, center, base, 3.4, tall - 2)
            }
            brush.arch(brush.sand, 156, 63, 5, 7)
            brush.arch(ink.deep, 156, 63, 3, 5.4)
            dome(brush)
        }

        private static func dome(_ brush: NativeEasternEuropeBrush) {
            let ink = brush.ink, brick = brush.brick
            brush.block(brick, 145, 36, 22, 17)
            brush.box(brush.sand, 144, 51, 24, 1.6)
            for (index, center) in [147.6, 151.8, 156, 160.2, 164.4].enumerated() {
                let tint = index < 3 ? brick : brush.shade(brick)
                brush.arch(brush.sand, center, 40, 5.2, 7.4)
                brush.arch(tint, center, 40, 3.8, 6.2)
                brush.arch(ink.deep, center, 50, 2, 11)
            }
            let tile = roof(brush), crest = [142.6, 147, 151.2, 155.8, 160.4, 164.8, 169.4]
            for (index, start) in crest.dropLast().enumerated() {
                let end = crest[index + 1],
                    tint = index < 2 ? brush.lit(tile, 0.14) : index < 4 ? tile : brush.shade(tile)
                brush.shape(tint, [(156, 15), (start, 37), ((start + end) / 2, 33.6), (end, 37)])
            }
            brush.cross(156, 15.6, 7)
        }

        private static func cliff(_ brush: NativeEasternEuropeBrush) {
            let rock = brush.dim(brush.sand, 0.2)
            brush.shape(
                rock,
                [
                    (92, 122), (98, 112), (104, 106), (107, 96), (114, 90), (124, 86), (190, 85), (204, 88), (221, 86),
                    (221, 122),
                ])
            brush.shape(
                brush.lit(rock, 0.36),
                [(98, 112), (104, 106), (107, 96), (114, 90), (124, 86), (130, 87), (122, 96), (116, 106), (110, 113)])
            brush.shape(
                brush.dim(rock, 0.22),
                [(130, 87), (150, 86), (146, 98), (138, 106), (140, 122), (122, 122), (124, 108), (122, 96)])
            brush.shape(
                brush.dim(rock, 0.32),
                [(172, 86), (190, 85), (188, 98), (196, 108), (192, 122), (172, 122), (178, 106)])
            for crack in [
                [(158.0, 90.0), (155, 100), (160, 110)], [(208, 92), (204, 102), (210, 112)], [(112, 98), (110, 106)],
            ] {
                brush.line(brush.dim(rock, 0.42), 0.9, crack)
            }
        }

        static let lake: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), rock = brush.dim(brush.sand, 0.32)
            for (left, base, wide, tall) in [(94.0, 122.0, 18.0, 9.0), (128, 122, 22, 9), (166, 122, 26, 10)] {
                brush.boulder(rock, left, base, wide, tall)
            }
            brush.tree(152, 121, 14, 20)
            brush.tree(205, 121, 15, 22)
            for (left, base, wide) in [(112.0, 120.0, 14.0), (144, 121, 13), (188, 121, 16), (207, 121, 16)] {
                brush.shrub(left, base, wide, wide * 0.42)
            }
            context.water(top: 119.6, from: 8, ink)
            for (left, wide) in [(90.0, 24.0), (124, 30), (164, 57)] { brush.box(ink.pale, left, 119.8, wide, 1) }
            brush.ripples([(40, 123, 16), (82, 126, 14), (112, 123.4, 14), (190, 125, 16)])
            brush.shape(ink.pale, [(136, 121.6), (142, 122.4), (160, 122.4), (167, 120.8), (162, 126), (140, 126)])
            brush.shape(ink.roof, [(137, 123.4), (142, 124), (160, 124), (165, 123), (162, 126), (140, 126)])
            brush.line(ink.ridge, 0.9, [(148, 122), (156, 122)])
            context.ground(ink)
        }

        static func pelican(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let climb = 1 - pow(1 - travel, 2), flap = sin(travel * 12 + 4.2) * 0.46 + 0.56
            let brush = NativeEasternEuropeBrush(context, ink)
                .moved(26 + 40 * travel, 108 - 74 * climb - flap * 1.2)
                .turned(-12 * (1 - travel), (0, 0))
            let far = NativeEasternEuropeWing(root: (5, -2), span: 19 * flap + 1, chord: 8, sweep: 9)
            brush.wing(far, cover: ink.ridge, flight: ink.deep)
            brush.shape(ink.stone, [(-8, -1.6), (-15, -1), (-15.6, 1.8), (-8, 2.4)])
            brush.shape(ink.ridge, [(-8, 2.6), (-14, 3.2), (-13.4, 4.8), (-7, 4)])
            brush.blob(ink.pale, [(-10, 0), (-4, -4), (5, -4.6), (11, -2.6), (9, 2.4), (1, 4.6), (-7, 3.4)])
            brush.blob(ink.stone, [(-8, 2), (0, 2.4), (8, 1.4), (3, 4), (-4, 4.2)])
            brush.blob(
                ink.pale, [(6, -3), (8.6, -8), (13, -10), (16.6, -8.6), (16, -5.6), (12.6, -4), (12, 0), (8, 1)])
            brush.line(ink.stone, 1, [(9.6, -8.6), (6.4, -8.4)])
            brush.line(ink.stone, 1, [(9.8, -7.6), (7, -6.4)])
            brush.blob(ink.accent, [(15.6, -6.4), (24, -4.4), (32, -3), (26, -1), (19, -1.6), (15.4, -4)])
            brush.shape(ink.ridge, [(15.8, -8), (24, -5.8), (33, -3.8), (33.4, -2.2), (24, -4.4), (15.8, -6)])
            brush.oval(ink.deep, 14, -8.2, 1.3, 1.3)
            brush.wing(
                NativeEasternEuropeWing(root: (4, -2), span: 25 * flap, chord: 10.6, sweep: -8), cover: ink.stone,
                flight: ink.deep)
        }
    }
#endif
