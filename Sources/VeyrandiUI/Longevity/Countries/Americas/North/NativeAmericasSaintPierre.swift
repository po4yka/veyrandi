#if os(iOS)
    import SwiftUI

    enum NativeSaintPierreScene {
        static let hills: NativeCountryDrawing = { context, ink in
            context.americasCloud(ink.haze, 70, base: 46, width: 36)
            context.americasCloud(ink.haze, 112, base: 32, width: 42)
            context.americasLand(ink.haze, [(46, 132), (66, 98), (92, 80), (124, 70), (156, 74), (190, 62), (222, 60)])
            context.americasLand(
                ink.slope, [(26, 132), (48, 110), (76, 96), (108, 86), (144, 84), (182, 76), (222, 72)])
            context.americasSmooth(ink.mid, [(150, 132), (158, 104), (170, 82), (182, 76), (222, 72), (222, 132)])
            for (left, base, width) in [(82.0, 97.0, 9.0), (128.0, 87.0, 8.0), (206.0, 77.0, 10.0)] {
                context.americasStones(ink, [(left, base, width)])
            }
        }

        static let town: NativeCountryDrawing = { context, ink in
            let cream = ink.accent.mix(with: ink.pale, by: 0.5), mint = ink.leaf.mix(with: ink.pale, by: 0.5)
            let upper: [(Double, Double, Color)] = [
                (98, 21, ink.roof), (123, 23, ink.pale), (150, 21, cream), (199, 24, ink.roof),
            ]
            for home in upper {
                house(
                    &context, ink, frame: CGRect(x: home.0, y: 84, width: home.1, height: 20), color: home.2,
                    gabled: true)
            }
            context.americasFoliage(
                ink.leaf, ink.americasLeafShade,
                [(92, 102, 10), (121, 100, 9), (147, 99, 9), (176, 98, 13), (190, 98, 12)], floor: 116)
            let lower: [(Double, Double, Color)] = [
                (82, 23, ink.pale), (107, 22, mint), (131, 25, ink.americasSand),
                (158, 18, ink.accent), (198, 27, cream),
            ]
            for home in lower {
                house(
                    &context, ink, frame: CGRect(x: home.0, y: 101, width: home.1, height: 20), color: home.2,
                    gabled: home.1 < 23)
            }
        }

        private static func house(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, frame: CGRect, color: Color, gabled: Bool
        ) {
            let left = frame.minX, top = frame.minY, width = frame.width, base = frame.maxY
            let shade = color.mix(with: ink.ridge, by: 0.3)
            context.americasBox(color, left, top, width, frame.height)
            if gabled {
                context.americasShape(
                    color, [(left, top + 0.4), (left + width / 2, top - 11), (left + width, top + 0.4)])
                context.americasLine(
                    ink.ridge, 2,
                    [(left - 1.4, top + 1.4), (left + width / 2, top - 11.4), (left + width + 1.4, top + 1.4)])
                context.americasBox(ink.pale, left + width / 2 - 2.6, top - 5.6, 5.2, 6)
                context.americasBox(ink.deep, left + width / 2 - 1.6, top - 4.6, 3.2, 4)
            } else {
                context.americasShape(
                    ink.ridge,
                    [
                        (left - 1.6, top + 1), (left + 2, top - 9), (left + width - 2, top - 9),
                        (left + width + 1.6, top + 1),
                    ])
                for place in [0.22, 0.62] {
                    let start = left + width * place
                    context.americasBox(ink.pale, start, top - 7, 5, 6)
                    context.americasBox(ink.deep, start + 1.2, top - 5.8, 2.6, 4)
                    context.americasShape(
                        color, [(start - 1, top - 6.6), (start + 2.5, top - 10), (start + 6, top - 6.6)])
                }
                context.americasBox(ink.americasSandShade, left + width * 0.5 - 1.4, top - 13, 2.8, 5)
            }
            for row in stride(from: top + 3.4, to: base - 1, by: 3.4) {
                context.americasBox(shade, left, row, width, 0.7)
            }
            for place in [0.1, 0.72] {
                let start = left + width * place
                context.americasBox(ink.pale, start - 0.8, top + 3.6, 5.2, 7.4)
                context.americasBox(ink.deep, start + 0.2, top + 4.6, 3.2, 5.4)
            }
            let porch = left + width * 0.5 - 3
            context.americasBox(ink.pale, porch - 1, top + 7, 7.4, base - top - 7)
            context.americasBox(ink.roof, porch + 0.6, top + 9.4, 4.2, base - top - 9.4)
            context.americasShape(
                ink.ridge, [(porch - 2, top + 7.4), (porch + 2.7, top + 3.4), (porch + 7.4, top + 7.4)])
        }

        static let port: NativeCountryDrawing = { context, ink in
            context.americasShape(ink.mid, [(20, 132), (34, 121), (222, 121), (222, 132)])
            context.americasShape(ink.stone, [(72, 121), (78, 118.6), (222, 118.6), (222, 124), (74, 124)])
            for left in stride(from: 80.0, to: 222, by: 12) { context.americasBox(ink.slope, left, 120.4, 6, 1) }
            context.americasShape(ink.ridge, [(142, 132), (150, 121), (158, 117), (214, 117), (222, 119), (222, 132)])
            for (left, base, width) in [
                (144.0, 130.0, 12.0), (154.0, 126.0, 12.0), (164.0, 130.0, 14.0), (190.0, 130.0, 13.0),
                (202.0, 125.0, 12.0), (211.0, 130.0, 12.0),
            ] {
                context.americasShape(
                    ink.slope,
                    [
                        (left, base - 2), (left + 2, base - width * 0.5), (left + width * 0.7, base - width * 0.54),
                        (left + width, base - 2),
                    ])
                context.americasShape(
                    ink.mid,
                    [
                        (left + width * 0.5, base), (left + width * 0.7, base - width * 0.54), (left + width, base - 2),
                        (left + width * 0.9, base),
                    ])
            }
            lighthouse(&context, ink)
            context.americasRipples(ink.pale, [(44, 124, 14), (86, 127, 20), (120, 125.4, 14)])
            context.ground(ink)
        }

        private static func lighthouse(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            context.americasShape(ink.stone, [(171, 120), (173, 111), (199, 111), (201, 120)])
            context.americasShape(ink.slope, [(190, 120), (190, 111), (199, 111), (201, 120)])
            context.americasShape(ink.pale, [(176, 112), (179, 38), (193, 38), (196, 112)])
            context.americasShape(ink.stone, [(188.4, 112), (188, 38), (193, 38), (196, 112)])
            context.americasShape(ink.roof, [(177.8, 68), (178.9, 40), (193.1, 40), (194.2, 68)])
            context.americasShape(ink.americasSandShade, [(188.2, 68), (188, 40), (193.1, 40), (194.2, 68)])
            for top in [48.0, 76.0, 92.0] {
                context.americasPill(ink.deep, 182, top, 3.4, 6)
            }
            context.americasBox(ink.deep, 183, 102, 5, 10)
            context.americasShape(ink.ridge, [(178, 39.6), (175, 35.6), (197, 35.6), (194, 39.6)])
            context.americasBox(ink.ridge, 174.6, 30, 22.8, 1.1)
            for left in stride(from: 175.0, to: 198, by: 3.6) { context.americasBox(ink.ridge, left, 30, 0.9, 6) }
            context.americasBox(ink.haze, 180, 23, 12, 12.6)
            context.americasBox(ink.accent, 184, 26, 4, 8)
            for left in [180.0, 185.6, 191.0] { context.americasBox(ink.roof, left, 23, 1.2, 12.6) }
            context.americasShape(
                ink.roof, [(178, 23.4), (181, 18.6), (184, 15.6), (188, 15.6), (191, 18.6), (194, 23.4)])
            context.americasShape(
                ink.americasSandShade, [(188, 23.4), (186.6, 15.6), (188, 15.6), (191, 18.6), (194, 23.4)])
            context.disc(CGPoint(x: 186, y: 14.4), 1.7, ink.roof)
            context.americasLine(ink.ridge, 0.9, [(186, 13), (186, 8)])
        }

        static let dory: NativeCountryTravel = { context, ink, travel in
            let place = CGPoint(x: 12 + 36 * travel, y: 124.4 + sin(travel * 19) * 0.9)
            context.americasWake(ink, stern: CGPoint(x: place.x + 4, y: 123.8), bow: place.x + 39, travel: travel)
            let local = context.americasPlaced(place, turn: -2 + sin(travel * 19 + 1) * 2.4)
            let puff = 2.6 + sin(travel * 14) * 1.2
            let sail = ink.americasWood.mix(with: ink.roof, by: 0.5)
            local.americasLine(ink.ridge, 1.7, [(24, -4), (22.6, -41)])
            local.americasShape(
                sail, [(9, -38), (27, -46), (29 + puff, -28), (28.6, -10), (8, -11.6), (6.6 + puff, -24)])
            local.americasShape(
                sail.mix(with: ink.ridge, by: 0.3),
                [(20, -43), (27, -46), (29 + puff, -28), (28.6, -10), (19, -10.8), (21.4 + puff, -26)])
            for part in [0.34, 0.68] {
                let top = (9 + 18 * part, -38 - 8 * part), low = (8 + 20.6 * part, -11.6 + 1.6 * part)
                local.americasBend(ink.americasWood, 0.8, [top, ((top.0 + low.0) / 2 + puff, -25), low])
            }
            local.americasLine(ink.americasWood, 1.6, [(7, -37.4), (29, -47)])
            local.americasShape(
                ink.accent, [(-4, -12), (3, -7.6), (16, -6), (28, -6.4), (38, -9), (45, -14), (38, 1.4), (6, 1.4)])
            local.americasShape(ink.americasWood, [(1, -3.4), (18, -2), (40, -3.8), (38, 1.4), (6, 1.4)])
            local.americasBend(ink.leaf, 1.8, [(-4, -12), (6, -7.4), (18, -5.8), (32, -7), (45, -14)])
            local.americasLine(ink.pale, 0.9, [(1.6, -3.6), (18, -2.2), (39.6, -4)])
            local.americasLine(ink.americasWood, 1.3, [(-2, -9), (-7.6, 1.6)])
            local.americasShape(ink.americasWood, [(-6.6, -2), (-9.8, 1.4), (-7.4, 2.6), (-5.2, -1.4)])
        }
    }
#endif
