#if os(iOS)
    import SwiftUI

    enum NativePolandScene {
        static let skyline: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.fluff(66, 40, 28)
            let far = ink.slope
            for (left, top, wide) in [(62.0, 92.0, 16.0), (100, 78, 20), (176, 58, 22), (197, 62, 26)] {
                brush.block(far, left, top, wide, 120 - top)
                brush.shape(far, [(left - 1, top), (left + wide / 2, top - wide * 0.7), (left + wide + 1, top)])
            }
            brush.block(brush.dim(far, 0.1), 190, 34, 17, 80)
            for (left, tall) in [(190.0, 8.0), (196.4, 12), (203, 8)] {
                brush.cone(brush.dim(far, 0.1), left + 2, 34, 4, tall)
            }
            for center in [195.0, 201.6] { brush.arch(brush.dim(far, 0.4), center, 52, 3, 13) }
        }

        private static func gabled(_ brush: NativeEasternEuropeBrush, _ frame: CGRect, _ color: Color, _ rows: Int) {
            let ink = brush.ink, left = frame.minX, top = frame.minY, wide = frame.width
            brush.block(color, left, top, wide, frame.height)
            let steps: [(Double, Double)] = [(0.08, 5), (0.22, 10), (0.36, 15)]
            for (inset, rise) in steps {
                brush.block(color, left + wide * inset, top - rise, wide * (1 - inset * 2), 5.4)
            }
            for (inset, rise) in steps {
                brush.box(ink.pale, left + wide * inset - 0.6, top - rise - 0.9, wide * (1 - inset * 2) + 1.2, 1.1)
            }
            brush.box(ink.pale, left - 0.6, top - 0.6, wide + 1.2, 1.2)
            brush.arch(ink.deep, left + wide / 2, top - 5.6, 2.8, 5)
            brush.panes(
                CGRect(x: left + 2, y: top + 4, width: wide - 4, height: frame.height - 18), columns: 3, rows: rows)
            brush.arch(ink.pale, left + wide / 2, frame.maxY, 6.4, 10.4)
            brush.arch(ink.ridge, left + wide / 2, frame.maxY, 4.4, 9)
        }

        static let houses: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            gabled(brush, CGRect(x: 72, y: 82, width: 17, height: 36), ink.pale, 2)
            gabled(brush, CGRect(x: 180, y: 70, width: 19, height: 48), brush.sand, 3)
            gabled(brush, CGRect(x: 200, y: 76, width: 21, height: 42), brush.lit(ink.leaf, 0.44), 3)
            for center in [109.0, 169] { tower(brush, center) }
            brush.tree(64, 118, 12, 18)
        }

        private static func tower(_ brush: NativeEasternEuropeBrush, _ center: Double) {
            let ink = brush.ink, brick = brush.brick
            brush.drum(brick, (center, 119), 30, 53, top: 0.96)
            for (side, top) in [
                (-0.4, 76.0), (-0.1, 82), (0.14, 74), (-0.32, 92), (0.08, 98), (-0.42, 106), (-0.04, 110), (0.2, 88),
            ] { brush.box(brush.dim(brick, 0.2), center + side * 30, top, 4.6, 1) }
            for (side, base) in [(-6.6, 80.0), (3.4, 80), (-1.6, 98)] {
                brush.arch(brush.dim(brick, 0.3), center + side, base + 1, 5, 9)
                brush.arch(ink.deep, center + side, base, 2.8, 7)
            }
            brush.band(ink.pale, (center, 88), 29.4, 1.2)
            brush.corbels(center, 69, 29, count: 9)
            brush.drum(brick, (center, 69.4), 31, 5)
            brush.spire(ink.roof, center, 64.6, 34, 17)
        }

        static let crane: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), wood = brush.dim(ink.roof, 0.56)
            let bright = brush.lit(wood, 0.2)
            brush.block(wood, 124, 74, 30, 45)
            brush.arch(ink.deep, 139, 119, 20, 32)
            for left in [126.0, 151] { brush.line(bright, 0.8, [(left, 76), (left, 117)]) }
            stage(brush, CGRect(x: 121, y: 55, width: 36, height: 21), wood)
            stage(brush, CGRect(x: 118, y: 33, width: 42, height: 23), wood)
            brush.shape(ink.roof, [(114.6, 35), (137, 8), (141, 8), (163.4, 35)])
            brush.shape(brush.shade(ink.roof), [(146, 35), (139, 8), (141, 8), (163.4, 35)])
            brush.shape(wood, [(121, 34.4), (139, 13), (157, 34.4)])
            for part in [0.3, 0.6] {
                let half = 18 * (1 - part)
                brush.line(bright, 0.8, [(139 - half, 34.4 - 21.4 * part), (139 + half, 34.4 - 21.4 * part)])
            }
            brush.box(ink.deep, 136.6, 24, 4.8, 6.6)
            brush.box(ink.pale, 48, 117.4, 173, 1.5)
            brush.shape(brush.dim(ink.stone, 0.24), [(48, 118.8), (221, 118.8), (221, 123), (45, 123)])
            for left in stride(from: 56.0, to: 221, by: 14) { brush.box(ink.ridge, left, 118.8, 1.6, 4.4) }
            context.water(top: 122, from: 8, ink)
            brush.ripples([(62, 126.4, 15), (176, 124.8, 16), (196, 127, 14)])
            context.ground(ink)
        }

        private static func stage(_ brush: NativeEasternEuropeBrush, _ frame: CGRect, _ wood: Color) {
            let bright = brush.lit(wood, 0.2)
            brush.block(wood, frame.minX, frame.minY, frame.width, frame.height)
            for index in 1..<8 {
                let left = frame.minX + frame.width * Double(index) / 8
                brush.line(brush.dim(wood, 0.3), 0.7, [(left, frame.minY + 2), (left, frame.maxY - 2)])
            }
            brush.box(bright, frame.minX - 1, frame.minY - 0.6, frame.width + 2, 1.6)
            brush.box(bright, frame.minX - 1, frame.maxY - 1.6, frame.width + 2, 1.6)
            for part in [0.12, 0.76] {
                brush.box(brush.ink.pale, frame.minX + frame.width * part - 0.7, frame.minY + 5.2, 5.6, 6.6)
                brush.box(brush.ink.deep, frame.minX + frame.width * part, frame.minY + 6, 4.2, 5)
            }
        }

        static func cargo(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let base = NativeEasternEuropeBrush(context, ink), sail = min(1, travel / 0.55)
            let left = 18 + 102 * sail * (2 - sail), lift = max(0, (travel - 0.55) / 0.45)
            let height = 105.4 - 21.4 * lift * lift * (3 - 2 * lift), wood = base.dim(ink.roof, 0.4)
            let hook = travel < 0.55 ? 84 + 21.4 * max(0, (travel - 0.36) / 0.19) : height
            base.box(ink.deep, 133, 52.4, 12, 3)
            base.wheel(139, 58.6, radius: 4, spokes: 3, turn: -travel * 14)
            for side in [-1.0, 1] { base.line(ink.stone, 0.9, [(139 + side * 3, 55), (139 + side, hook - 8)]) }
            base.shape(ink.stone, [(137.6, hook - 9), (140.4, hook - 9), (139.8, hook - 6.6), (138.2, hook - 6.6)])
            let boat = base.moved(left, 126 + sin(travel * 14) * 0.3)
            if travel < 0.55 { boat.wake(-10, -1.4, 11, travel * 20) }
            for spot in [10.6, 27] { barrel(boat, spot, -2) }
            if travel < 0.55 { barrel(boat, 18.8, -11.4) }
            boat.shape(wood, [(-6, -5.6), (-1, -3.4), (37, -3.4), (43, -6), (39, 1.4), (-1, 1.4)])
            boat.line(boat.lit(wood, 0.4), 0.9, [(-4, -2.4), (0, -1.4), (37, -1.4), (41, -3.4)])
            if travel >= 0.55 {
                base.line(
                    ink.stone, 0.8,
                    [(133.8, hook + 6), (133.8, hook), (139, hook - 7), (144.2, hook), (144.2, hook + 6)])
                barrel(base, 139, hook + 9.6)
            }
        }

        private static func barrel(_ brush: NativeEasternEuropeBrush, _ center: Double, _ base: Double) {
            let wood = brush.dim(brush.ink.accent, 0.12), hoop = brush.dim(brush.ink.accent, 0.66)
            let half = [(7.6, 2.4), (6.2, 1.3), (4, 0.5), (0, 0), (-4, 0.5), (-6.2, 1.3), (-7.6, 2.4)]
            brush.shape(
                wood,
                half.map { (center + $0.0, base - $0.1) } + half.reversed().map { (center + $0.0, base - 10.6 + $0.1) })
            for stave in [3.6, 7] {
                brush.line(brush.dim(wood, 0.3), 0.7, [(center - 7, base - stave), (center + 7, base - stave)])
            }
            for (side, inset) in [(-7.4, 1.8), (-4, 0.4), (3, 0.4), (6.4, 1.8)] {
                brush.box(hoop, center + side, base - 10.6 + inset, 1, 10.6 - inset * 2)
            }
        }
    }
#endif
