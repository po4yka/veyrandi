#if os(iOS)
    import SwiftUI

    enum NativeGuyanaScene {
        static let trees: NativeCountryDrawing = { context, ink in
            context.americasCloud(ink.haze, 66, base: 50, width: 40)
            context.americasCloud(ink.haze, 176, base: 40, width: 38)
            context.americasLand(ink.haze, [(34, 132), (54, 104), (80, 92), (120, 88), (222, 80)])
            context.americasFoliage(
                ink.leaf, ink.americasLeafShade, [(58, 109, 12), (68, 104, 15), (80, 101, 16), (92, 99, 16)], floor: 122
            )
            context.americasPalm(ink, CGPoint(x: 76, y: 120), height: 46, lean: -4)
        }

        static let market: NativeCountryDrawing = { context, ink in
            tower(&context, ink)
            hall(&context, ink, left: 88, width: 40, top: 84)
            hall(&context, ink, left: 166, width: 40, top: 84)
            hall(&context, ink, left: 206, width: 40, top: 84)
            hall(&context, ink, left: 124, width: 46, top: 80)
        }

        private static func hall(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, left: Double, width: Double, top: Double
        ) {
            let middle = left + width / 2, base = 121.0
            context.americasBox(ink.pale, left, top, width, base - top)
            context.americasShape(ink.pale, [(left, top + 0.4), (middle, top - 12), (left + width, top + 0.4)])
            context.americasShape(
                ink.roof,
                [
                    (left - 2.6, top + 1.6), (middle, top - 15), (left + width + 2.6, top + 1.6),
                    (left + width - 1.4, top + 1.6), (middle, top - 11), (left + 1.4, top + 1.6),
                ])
            context.americasBox(ink.roof, left, top + 0.6, width, 1.8)
            context.disc(CGPoint(x: middle, y: top - 4.6), 2.6, ink.roof)
            context.disc(CGPoint(x: middle, y: top - 4.6), 1.5, ink.ridge)
            let columns = Int(width / 6.4), step = (width - 3) / Double(columns)
            for index in 0..<columns {
                let place = left + 1.5 + Double(index) * step
                context.americasBox(ink.ridge, place + 1.4, top + 5, step - 2.8, 6.4)
                context.americasBox(ink.stone, place + 1.4, top + 7.6, step - 2.8, 0.9)
                context.americasBox(ink.haze, place + 1.4, top + 14, step - 2.8, 5.4)
                context.americasPill(ink.deep, place + 1.2, top + 24.6, step - 2.4, 8)
                context.americasBox(ink.deep, place + 1.2, top + 28.6, step - 2.4, base - top - 28.6)
                context.americasBox(ink.roof, place - 0.5, top + 2, 1, base - top - 2)
            }
            context.americasBox(ink.roof, left + width - 1.4, top + 2, 1.2, base - top - 2)
            context.americasBox(ink.roof, left, top + 12, width, 1.1)
            context.americasBox(ink.americasSandShade, left - 1, top + 20.6, width + 2, 2.8)
        }

        private static func tower(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            context.americasShape(ink.pale, [(134, 76), (135.6, 34), (158.4, 34), (160, 76)])
            context.americasShape(ink.stone, [(152, 76), (151.6, 34), (158.4, 34), (160, 76)])
            for (left, right, top) in [(133.6, 160.4, 70.0), (134.4, 159.6, 57.0)] {
                context.americasBox(ink.roof, left, top, right - left, 1.8)
            }
            for (low, high) in [(134.4, 136.0), (143.2, 143.6), (151.8, 151.4), (159.6, 158.0)] {
                context.americasLine(ink.roof, 1.8, [(low, 76), (high, 34)])
            }
            for (left, top) in [(137.4, 60.6), (145.4, 60.6), (153.6, 60.6)] {
                context.americasPill(ink.ridge, left, top, 4.6, 7.4)
            }
            context.americasBox(ink.roof, 133, 54.4, 28, 2.6)
            context.americasBox(ink.roof, 133.4, 32.4, 27.2, 2.4)
            context.disc(CGPoint(x: 145, y: 44.6), 8.4, ink.roof)
            context.disc(CGPoint(x: 145, y: 44.6), 7, ink.pale)
            for (place, size) in [(0.0, 1.0), (90.0, 1.0), (180.0, 1.0), (270.0, 1.0)] {
                let angle = place * .pi / 180
                context.disc(CGPoint(x: 145 + cos(angle) * 5.4, y: 44.6 + sin(angle) * 5.4), size * 0.7, ink.deep)
            }
            context.americasLine(ink.deep, 1.2, [(145, 40.4), (145, 44.6), (148.4, 46.4)])
            context.americasBox(ink.ridge, 154.4, 39, 2.6, 11)
            context.americasShape(ink.pale, [(136, 32.6), (137, 27), (157, 27), (158, 32.6)])
            for left in [138.6, 143.2, 147.8, 152.4] { context.americasBox(ink.deep, left, 27.8, 3, 4.4) }
            context.americasShape(ink.roof, [(133, 27.4), (139, 20), (144.6, 9), (149.4, 9), (155, 20), (161, 27.4)])
            context.americasShape(
                ink.americasSandShade, [(151.6, 27.4), (150, 18), (147, 9), (149.4, 9), (155, 20), (161, 27.4)])
            context.americasBox(ink.pale, 143.4, 7.4, 7.2, 1.8)
            context.americasLine(ink.ridge, 1, [(147, 7.6), (147, 3)])
        }

        static let wharf: NativeCountryDrawing = { context, ink in
            context.americasShape(ink.mid, [(20, 132), (34, 121), (222, 121), (222, 132)])
            context.americasBox(ink.americasWood, 84, 119.4, 138, 3)
            context.americasBox(ink.ridge, 84, 122.4, 138, 1.2)
            for left in stride(from: 87.0, to: 222, by: 11) { context.americasBox(ink.ridge, left, 122, 2.2, 8) }
            for (left, color) in [
                (98.0, ink.accent), (109.0, ink.leaf), (178.0, ink.accent), (189.0, ink.roof), (200.0, ink.leaf),
            ] {
                context.americasBox(ink.americasWood, left + 0.8, 112, 0.9, 7.6)
                context.americasBox(ink.americasWood, left + 7.4, 112, 0.9, 7.6)
                context.americasBox(ink.americasSand, left + 0.4, 115.6, 8.4, 3.8)
                context.americasShape(color, [(left - 1, 112.4), (left + 1, 109), (left + 8, 109), (left + 10, 112.4)])
            }
            context.americasRipples(ink.pale, [(44, 124, 14), (106, 126, 18), (150, 127, 22), (192, 125.6, 16)])
            context.ground(ink)
        }

        static let riverTaxi: NativeCountryTravel = { context, ink, travel in
            let place = CGPoint(x: 10 + 40 * travel, y: 124.6 + sin(travel * 24) * 0.7)
            context.americasWake(ink, stern: CGPoint(x: place.x + 3, y: 125), bow: place.x + 47, travel: travel)
            let local = context.americasPlaced(place, turn: -4 + sin(travel * 24 + 1) * 1.4)
            for left in [6.0, 17.0, 28.0] { local.americasBox(ink.ridge, left, -18, 1.1, 13) }
            for left in [8.0, 14.6, 21.2] { local.americasBox(ink.roof, left, -9.4, 4.6, 4.4) }
            local.americasShape(ink.leaf, [(2, -18), (5, -21), (30, -21), (34, -18)])
            local.americasBox(ink.pale, 2, -18.4, 32, 1.4)
            local.americasShape(ink.haze, [(31, -7), (34, -13), (36, -13), (35, -7)])
            local.americasSmooth(
                ink.pale, [(-1, -6), (20, -5.6), (36, -7), (52, -10.6), (44, -1.6), (34, 2), (2, 2), (-1, -6)])
            local.americasSmooth(
                ink.accent,
                [(-0.6, -3.6), (20, -3), (36, -4), (49, -7.6), (44, -2.6), (20, -0.4), (0.2, -1), (-0.6, -3.6)])
            local.americasSmooth(ink.ridge, [(1, 0), (20, 0.8), (40, -0.2), (34, 2.4), (2, 2.4), (1, 0)])
            local.americasShape(ink.deep, [(-8, -12), (-2, -12), (-1, -5.6), (-6.6, -5.6)])
            local.americasBox(ink.accent, -8, -12.8, 6.4, 1.8)
            local.americasLine(ink.deep, 1.6, [(-4.6, -6), (-5.4, 2.6)])
        }
    }
#endif
