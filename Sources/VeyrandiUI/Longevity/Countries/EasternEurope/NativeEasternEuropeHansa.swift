#if os(iOS)
    import SwiftUI

    enum NativePolandScene {
        static let skyline: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.box(ink.slope, 160, 46, 60, 60)
            brush.box(ink.slope, 196, 30, 24, 40)
            brush.shape(ink.slope, [(194, 31), (201, 22), (220, 22), (220, 31)])
            brush.shape(ink.mid, [(158, 48), (164, 38), (196, 38), (196, 48)])
            for left in [166.0, 176.0, 186.0, 202.0, 212.0] { brush.box(ink.mid, left, 52, 3, 14) }
            brush.block(ink.pale, 141, 42, 12, 60)
            for top in [46.0, 56.0] {
                context.arches(CGRect(x: 141, y: top, width: 12, height: 8), count: 2, ink.ridge)
            }
            brush.box(ink.pale, 139.6, 40, 14.8, 2.6)
            brush.box(ink.leaf, 143, 33, 8, 7.4)
            brush.cone(ink.leaf, 147, 33.6, 9, 22)
            brush.box(ink.accent, 146.4, 7, 1.2, 6)
            brush.box(ink.slope, 58, 92, 26, 30)
            brush.shape(ink.slope, [(56, 92), (64, 82), (78, 82), (86, 92)])
        }

        static let houses: NativeCountryDrawing = { context, ink in
            let brick = ink.roof.mix(with: ink.pale, by: 0.35)
            let fronts: [(Double, Double, Color)] = [
                (128, 70, ink.pale), (145, 64, brick), (162, 72, ink.stone), (179, 62, ink.pale), (196, 70, ink.roof),
                (213, 66, ink.pale), (68, 88, ink.stone),
            ]
            for (index, front) in fronts.enumerated() {
                let brush = NativeEasternEuropeBrush(context, ink)
                let left = front.0, top = front.1, color = front.2
                brush.box(color, left, top, 16.4, 116 - top)
                if index.isMultiple(of: 2) {
                    brush.shape(color, [(left, top), (left + 8.2, top - 16), (left + 16.4, top)])
                    brush.line(ink.ridge, 1.2, [(left, top), (left + 8.2, top - 16), (left + 16.4, top)])
                } else {
                    for step in 0..<4 {
                        let inset = Double(step) * 2
                        brush.box(color, left + inset, top - 4.2 * Double(step + 1), 16.4 - inset * 2, 4.4)
                    }
                }
                brush.oval(ink.deep, left + 6.7, top - 7.4, 3, 3)
                context.windows(
                    CGRect(x: left + 0.6, y: top + 2, width: 15.2, height: 34), columns: 3, rows: 4, ink.deep)
                brush.box(ink.deep, left + 6.2, 108, 4, 8)
            }
        }

        static let crane: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.box(ink.deep, 96, 60, 20, 56)
            for left in [82.0, 113.0] {
                brush.block(ink.roof, left, 62, 17, 54)
                brush.box(brush.shade(ink.roof), left, 72, 17, 1.4)
                brush.cone(ink.ridge, left + 8.5, 63, 20, 12)
                for top in [78.0, 94.0] { brush.box(ink.deep, left + 4, top, 2.6, 6) }
            }
            brush.box(ink.ridge, 93, 34, 26, 32)
            for index in 0..<5 { brush.box(ink.mid, 95 + Double(index) * 5, 36, 1.2, 30) }
            brush.box(ink.deep, 90, 48, 32, 2.4)
            brush.box(ink.deep, 91, 63, 30, 2.4)
            brush.shape(ink.ridge, [(90, 36), (106, 14), (122, 36)])
            brush.line(ink.roof, 3, [(88, 37), (106, 13), (124, 37)])
            brush.box(ink.deep, 102, 26, 8, 14)
            brush.oval(ink.stone, 103.4, 28, 5.2, 5.2)
            context.water(top: 117, from: 22, ink)
            brush.box(ink.stone, 74, 114, 146, 4)
            brush.blob(
                ink.deep, [(78, 114), (82, 118), (96, 119), (118, 119), (132, 117), (138, 112), (132, 127), (86, 127)])
            brush.box(ink.pale, 86, 120.4, 44, 1.2)
            context.ground(ink)
        }

        static func cargo(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let top = 104 - 36 * travel, sway = 1.6 * sin(travel * 12) * (1 - travel)
            let brush = NativeEasternEuropeBrush(context, ink).moved(106 + sway, top)
            brush.line(ink.pale, 0.8, [(-sway, 31 - top), (0, -5)])
            brush.line(ink.pale, 0.8, [(-5, 0), (0, -5), (5, 0)])
            brush.blob(
                ink.accent, [(-5, 0), (0, -0.4), (5, 0), (7.6, 6.5), (5, 13), (0, 13.4), (-5, 13), (-7.6, 6.5)])
            brush.box(ink.deep, -5.6, 2.6, 11.2, 1.3)
            brush.box(ink.deep, -5.6, 9, 11.2, 1.3)
        }
    }
#endif
