#if os(iOS)
    import SwiftUI

    enum NativeSloveniaScene {
        static let alps: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.peak(
                NativeEasternEuropePeak(apex: (84, 50), left: 28, right: 140, base: 114, snow: 0.3, tint: ink.haze))
            brush.peak(
                NativeEasternEuropePeak(apex: (128, 28), left: 66, right: 196, base: 114, snow: 0.34, tint: ink.haze))
            brush.peak(
                NativeEasternEuropePeak(apex: (180, 38), left: 118, right: 250, base: 114, snow: 0.28, tint: ink.haze))
            let wood = ink.leaf.mix(with: ink.slope, by: 0.5)
            brush.land(wood, [(26, 117), (54, 102), (90, 96), (130, 98), (170, 88), (221, 80)])
            brush.land(brush.dim(wood, 0.16), [(48, 117), (90, 106), (140, 106), (221, 98)])
        }

        static let castle: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), rock = brush.dim(brush.sand, 0.2)
            brush.shape(
                rock, [(166, 114), (170, 100), (174, 84), (178, 72), (181, 62), (221, 58), (221, 114)])
            brush.shape(
                brush.lit(rock, 0.4), [(174, 84), (178, 72), (181, 62), (196, 61), (190, 76), (184, 90), (178, 104)])
            brush.shape(brush.dim(rock, 0.24), [(208, 60), (221, 58), (221, 114), (202, 114), (208, 94), (202, 78)])
            for crack in [[(196.0, 72.0), (193, 84), (198, 94)], [(184, 94), (187, 104)]] {
                brush.line(brush.dim(rock, 0.4), 0.9, crack)
            }
            brush.rampart(ink.pale, (184, 56), (221, 54), height: 9)
            brush.block(ink.pale, 190, 44, 16, 14)
            brush.panes(CGRect(x: 192, y: 47, width: 11, height: 5), columns: 3, rows: 1)
            brush.tiles(ink.roof, CGRect(x: 190, y: 36, width: 16, height: 8), inset: 4)
            brush.block(ink.pale, 206, 36, 15, 20)
            brush.panes(CGRect(x: 208, y: 40, width: 11, height: 11), columns: 2, rows: 2)
            brush.shape(ink.roof, [(203.6, 37), (211, 25), (221, 25), (221, 37)])
            brush.drum(ink.pale, (186, 62), 9, 18)
            brush.spire(ink.roof, 186, 44.4, 12.6, 12)
            for (left, base, wide) in [(170.0, 113.0, 16.0), (186, 110, 18), (203, 112, 20), (198, 90, 10)] {
                brush.shrub(left, base, wide, wide * 0.5)
            }
            context.water(top: 110, from: 12, ink)
            brush.box(brush.lit(ink.mid, 0.4), 40, 111.4, 40, 0.9)
        }

        private static func church(_ brush: NativeEasternEuropeBrush) {
            let ink = brush.ink, slate = ink.ridge
            brush.block(ink.pale, 126, 76, 38, 27)
            brush.panes(CGRect(x: 131, y: 82, width: 27, height: 12), columns: 4, rows: 1, arched: true)
            brush.tiles(ink.roof, CGRect(x: 126, y: 63, width: 38, height: 13), inset: 6)
            brush.block(ink.pale, 158, 82, 11, 21)
            brush.shape(ink.roof, [(156.6, 83), (162, 75), (168, 75), (171, 83)])
            brush.block(ink.pale, 105, 50, 15, 54)
            for (base, tall) in [(65.0, 10.0), (85, 6)] { brush.arch(ink.deep, 111.4, base, 5, tall) }
            for top in [48.8, 68.6, 90] { brush.box(ink.stone, 103.8, top, 17.4, 1.6) }
            brush.oval(ink.deep, 108.6, 71.4, 5.6, 5.6)
            brush.oval(ink.pale, 109.6, 72.4, 3.6, 3.6)
            brush.shape(slate, [(103, 49), (107, 43), (110, 36), (112.5, 14), (115, 36), (118, 43), (122, 49)])
            brush.shape(brush.shade(slate), [(115.4, 49), (113.8, 36), (112.5, 14), (115, 36), (118, 43), (122, 49)])
            brush.oval(ink.accent, 111.3, 12.2, 2.4, 2.4)
        }

        static let island: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), stone = brush.sand
            for (center, base, tall) in [(94.0, 110.0, 26.0), (126, 100, 30), (171, 106, 32), (180, 110, 24)] {
                brush.tree(center, base, tall * 0.62, tall)
            }
            brush.land(
                brush.dim(ink.leaf, 0.24),
                [(78, 119), (88, 110), (104, 103), (140, 101), (168, 104), (188, 112), (194, 119)].dropLast())
            church(brush)
            brush.shape(
                brush.dim(ink.leaf, 0.24),
                [(80, 119), (90, 109), (108, 104), (140, 102.6), (166, 104), (184, 110), (194, 119)])
            for row in 0..<7 {
                let top = 104 + Double(row) * 2.2, half = 4.6 + Double(row) * 0.5
                brush.box(brush.lit(stone, 0.4), 134 - half, top, half * 2, 1.2)
                brush.box(brush.dim(stone, 0.24), 134 - half, top + 1.2, half * 2, 1)
            }
            for (center, base, wide, tall) in [
                (85.0, 118.0, 13.0, 18.0), (97, 118, 16, 23), (116, 118, 14, 18), (152, 118, 15, 20),
                (165, 118, 16, 24),
                (178, 118, 15, 19), (188, 118.6, 11, 13),
            ] { brush.tree(center, base, wide, tall) }
            for (left, wide) in [(104.0, 10.0), (143, 9)] { brush.shrub(left, 118.4, wide, 5) }
            brush.shape(stone, [(76, 118), (196, 118), (198, 120.6), (74, 120.6)])
            brush.box(brush.dim(stone, 0.3), 75, 119.6, 122, 1.2)
            context.water(top: 120.4, from: 8, ink)
            brush.ripples([(88, 124.6, 13), (140, 123, 12), (172, 126, 16), (200, 122.8, 14)])
            for left in [205.0, 210, 215] { brush.box(ink.ridge, left, 116, 1.4, 11) }
            brush.reeds(200, 130, 5, 9)
            context.ground(ink)
        }

        static func pletna(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let place = NativeEasternEuropeBrush(context, ink).moved(18 + 46 * travel, 126.4)
            place.wake(-10, -1.2, 11, travel * 20)
            let brush = place.turned(sin(travel * 13) * 1.4, (20, 0)), wood = brush.dim(ink.roof, 0.36)
            let stroke = travel * 24, reach = sin(stroke) * 5, dip = max(0, cos(stroke)) * 2.4
            brush.line(brush.shade(wood), 1, [(8, -7), (2 + reach, 1 - dip)])
            for post in [12.0, 21, 30] { brush.line(ink.deep, 0.9, [(post, -4), (post, -14)]) }
            brush.box(ink.ridge, 13, -7, 17, 2)
            let stripes = 7
            for index in 0..<stripes {
                let left = 9 + Double(index) * 3.6
                let tint = index % 2 == 0 ? ink.accent : ink.pale
                brush.shape(
                    tint,
                    [
                        (left + (index == 0 ? 2 : 0), -17.4), (left + 3.7 - (index == stripes - 1 ? 2 : 0), -17.4),
                        (left + 3.7, -13), (left, -13),
                    ])
                brush.arch(tint, left + 1.85, -11.6, 3.6, 1.8)
            }
            brush.shape(wood, [(-4, -6.4), (3, -4.6), (31, -4.6), (45, -8), (38, -0.6), (31, 1.4), (4, 1.4), (-1, -1)])
            brush.line(brush.lit(wood, 0.4), 0.9, [(-2.6, -4.6), (4, -3), (31, -3), (42, -5.6)])
            brush.line(brush.shade(wood), 0.8, [(0, -1), (5, -0.2), (31, -0.2), (37, -1.6)])
            brush.line(brush.lit(wood, 0.6), 1.2, [(6, -8), (3, -4), (0 + reach, 1.6 - dip)])
            brush.shape(
                brush.lit(wood, 0.6),
                [(1 + reach, -0.6 - dip), (1.6 + reach, 2.4 - dip), (-1.4 + reach, 3 - dip), (-1 + reach, -0.2 - dip)])
        }
    }
#endif
