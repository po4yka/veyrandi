#if os(iOS)
    import SwiftUI

    enum NativeBelarusScene {
        static let park: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.fluff(100, 26, 24)
            brush.land(ink.slope, [(54, 122), (74, 104), (104, 98), (160, 96), (221, 98)])
            for (center, wide, tall) in [(64.0, 13.0, 20.0), (72, 13, 25), (212, 18, 40), (199, 14, 32)] {
                brush.tree(center, 113, wide, tall, brush.dim(ink.leaf, 0.14))
            }
            brush.block(ink.pale, 92, 80, 42, 33)
            brush.tiles(brush.brick, CGRect(x: 92, y: 65, width: 42, height: 15), inset: 7)
            brush.panes(CGRect(x: 97, y: 84, width: 32, height: 21), columns: 6, rows: 3)
            for center in [104.0, 120] {
                brush.box(ink.pale, center - 2.2, 69.6, 4.4, 5)
                brush.box(ink.deep, center - 1.2, 71, 2.4, 3.4)
                brush.cone(brush.brick, center, 70, 6.4, 4)
            }
        }

        static let castle: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            wall(brush, CGRect(x: 92, y: 90, width: 28, height: 25))
            wall(brush, CGRect(x: 144, y: 86, width: 22, height: 29))
            wall(brush, CGRect(x: 196, y: 88, width: 26, height: 27))
            tower(brush, CGRect(x: 75, y: 84, width: 20, height: 31), upper: 18, roof: 20)
            tower(brush, CGRect(x: 119, y: 72, width: 26, height: 43), upper: 22, roof: 27)
            brush.shape(ink.pale, [(121, 101), (132, 94), (143, 101)])
            brush.arch(ink.pale, 132, 115, 13, 16)
            brush.arch(ink.deep, 132, 115, 9.4, 13)
            tower(brush, CGRect(x: 164, y: 62, width: 36, height: 54), upper: 25, roof: 28)
        }

        private static func wall(_ brush: NativeEasternEuropeBrush, _ frame: CGRect) {
            let ink = brush.ink, brick = brush.brick
            brush.box(brick, frame.minX, frame.minY, frame.width, frame.height)
            brush.box(ink.stone, frame.minX, frame.maxY - 8, frame.width, 8)
            brush.box(brush.shade(brick), frame.minX, frame.minY - 2.6, frame.width, 2.6)
            brush.box(ink.pale, frame.minX, frame.minY + 10.6, frame.width, 1.4)
            brush.panes(
                CGRect(x: frame.minX + 2, y: frame.minY + 2.6, width: frame.width - 4, height: 6),
                columns: Int(frame.width / 6), rows: 1, arched: true, ink.pale)
        }

        private static func tower(
            _ brush: NativeEasternEuropeBrush, _ frame: CGRect, upper: Double, roof: Double
        ) {
            let ink = brush.ink, brick = brush.brick, wide = frame.width, center = frame.midX
            brush.block(brick, frame.minX, frame.minY, wide, frame.height)
            brush.box(ink.stone, frame.minX - 0.6, frame.maxY - 7, wide + 1.2, 7)
            brush.box(brush.shade(ink.stone), frame.minX + wide * 0.62, frame.maxY - 7, wide * 0.38 + 0.6, 7)
            let rows = frame.height > 45 ? 3 : 2, tall = (frame.height - 10) / Double(rows)
            for row in 0..<rows {
                let top = frame.minY + 2.6 + Double(row) * tall
                for part in [0.1, 0.4, 0.7] {
                    let color = part > 0.6 ? ink.stone : ink.pale
                    brush.arch(color, frame.minX + wide * (part + 0.1), top + tall * 0.74, wide * 0.2, tall * 0.74)
                }
                brush.box(ink.deep, center - wide * 0.05, top + tall * 0.24, wide * 0.1, tall * 0.4)
                brush.box(ink.pale, frame.minX - 0.6, top + tall * 0.84, wide + 1.2, 1)
            }
            octagon(brush, CGRect(x: center - wide * 0.39, y: frame.minY - upper, width: wide * 0.78, height: upper))
            spire(brush, (center, frame.minY - upper), wide * 0.96, roof)
        }

        private static func octagon(_ brush: NativeEasternEuropeBrush, _ frame: CGRect) {
            let ink = brush.ink, brick = brush.brick, wide = frame.width
            brush.box(ink.pale, frame.minX - 1.4, frame.maxY - 1.4, wide + 2.8, 1.8)
            for (start, size, tint, niche) in [
                (0.0, 0.27, brush.lit(brick, 0.12), ink.pale), (0.27, 0.46, brick, ink.pale),
                (0.73, 0.27, brush.shade(brick), ink.stone),
            ] {
                brush.box(tint, frame.minX + wide * start, frame.minY, wide * size, frame.height - 1.4)
                let middle = frame.minX + wide * (start + size / 2), base = frame.maxY - 3.4
                brush.arch(niche, middle, base, wide * size * 0.62, frame.height - 6.4)
                brush.arch(ink.deep, middle, base - 1.6, wide * size * 0.28, frame.height * 0.42)
            }
            brush.box(ink.pale, frame.minX - 1.4, frame.minY - 0.6, wide + 2.8, 1.8)
        }

        private static func spire(
            _ brush: NativeEasternEuropeBrush, _ eave: (Double, Double), _ width: Double, _ height: Double
        ) {
            let ink = brush.ink, tile = brush.dim(ink.roof, 0.34), half = width / 2, top = eave.1 - height
            func face(_ tint: Color, _ start: Double, _ end: Double) {
                brush.shape(
                    tint,
                    [
                        (eave.0 + half * start, eave.1), (eave.0 + half * start * 0.76, eave.1 - height * 0.16),
                        (eave.0, top), (eave.0 + half * end * 0.76, eave.1 - height * 0.16),
                        (eave.0 + half * end, eave.1),
                    ])
            }
            face(brush.lit(tile, 0.14), -1, -0.42)
            face(tile, -0.42, 0.44)
            face(brush.shade(tile), 0.44, 1)
            brush.line(ink.deep, 0.9, [(eave.0, top + 1), (eave.0, top - 5)])
            brush.oval(ink.accent, eave.0 - 1.4, top - 4, 2.8, 2.8)
        }

        static let pond: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.land(brush.lit(ink.leaf, 0.16), [(46, 126), (66, 117), (100, 113.6), (150, 114), (221, 113)])
            brush.shape(brush.sand, [(127, 114), (137, 114), (150, 129), (118, 129)])
            brush.land(brush.dim(ink.leaf, 0.24), [(20, 131), (44, 125), (74, 122), (104, 124), (120, 131)])
            brush.birch(56, 121, 12, 32)
            brush.birch(65.6, 122, 10, 25)
            brush.shrub(98, 118, 15, 6)
            brush.shrub(150, 119, 18, 7)
            brush.shrub(196, 119, 24, 8, brush.dim(ink.leaf, 0.16))
            for (left, top) in [(82.0, 127.0), (90, 125.6), (160, 125), (172, 127), (186, 125), (206, 126.6)] {
                brush.line(ink.pale, 0.9, [(left, top), (left, top - 2)])
                brush.oval(ink.accent, left - 0.9, top - 3.4, 1.8, 1.8)
            }
            context.ground(ink)
        }

        static func stork(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let climb = 1 - pow(1 - travel, 2), flap = sin(travel * 20 + 1.1) * 0.7 + 0.3
            let brush = NativeEasternEuropeBrush(context, ink)
                .moved(27 + 33 * travel, 107 - 82 * climb - flap * 1.4)
                .turned(-12 * (1 - travel), (0, 0))
            brush.wader(flap, body: ink.pale, flight: ink.deep, limb: ink.accent, neck: ink.pale)
        }
    }
#endif
