#if os(iOS)
    import SwiftUI

    enum NativeHungaryScene {
        static let city: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            context.sun(CGPoint(x: 111, y: 33), radius: 9, ink)
            brush.land(ink.haze, [(44, 122), (66, 100), (90, 92), (140, 90), (221, 88)])
            for (left, top, wide) in [(60.0, 90.0, 14.0), (204, 74, 20)] {
                brush.house(
                    CGRect(x: left, y: top, width: wide, height: 106 - top), roof: 6, columns: 3, rows: 2, brush.sand)
            }
        }

        static let parliament: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), roof = brush.shade(ink.roof)
            for (left, wide) in [(76.0, 54.0), (174, 54)] {
                brush.shape(roof, [(left, 71), (left + 5, 60), (left + wide - 5, 60), (left + wide, 71)])
                for index in 0..<4 {
                    let center = left + 9 + Double(index) * 12
                    brush.box(ink.pale, center - 1.4, 64, 2.8, 5)
                    brush.cone(ink.pale, center, 64.4, 4, 5)
                }
                bays(brush, CGRect(x: left, y: 71, width: wide, height: 35))
            }
            brush.block(ink.pale, 126, 62, 52, 44)
            brush.panes(CGRect(x: 133, y: 68, width: 38, height: 14), columns: 6, rows: 1, arched: true)
            brush.panes(CGRect(x: 133, y: 88, width: 38, height: 9), columns: 6, rows: 1, arched: true)
            brush.box(ink.stone, 125, 84, 54, 1.4)
            brush.shape(roof, [(125, 62), (134, 54), (170, 54), (179, 62)])
            dome(brush)
            for center in [129.0, 175] { turret(brush, center, CGSize(width: 8, height: 60), 19) }
            for center in [79.0, 97, 207, 218] { turret(brush, center, CGSize(width: 7, height: 45), 14) }
        }

        private static func bays(_ brush: NativeEasternEuropeBrush, _ frame: CGRect) {
            let ink = brush.ink, count = Int(frame.width / 6.4), step = frame.width / Double(count)
            brush.box(ink.pale, frame.minX, frame.minY, frame.width, frame.height)
            brush.box(ink.stone, frame.minX, frame.minY + 16.6, frame.width, 1.3)
            for index in 0..<count {
                let center = frame.minX + step * (Double(index) + 0.5)
                brush.arch(ink.ridge, center, frame.minY + 15, 3.2, 11)
                brush.arch(ink.deep, center, frame.maxY, 4.2, 14)
                brush.box(ink.stone, center + step / 2 - 0.7, frame.minY - 1, 1.4, frame.height + 1)
                brush.cone(ink.pale, center + step / 2, frame.minY + 0.6, 2.4, 6)
            }
        }

        private static func turret(
            _ brush: NativeEasternEuropeBrush, _ center: Double, _ size: CGSize, _ spire: Double
        ) {
            let ink = brush.ink, top = 106 - size.height, wide = size.width
            brush.block(ink.pale, center - wide / 2, top, wide, size.height)
            for drop in [4.0, 15, 26] where drop + 10 < size.height {
                brush.arch(ink.deep, center - 0.4, top + drop + 8, wide * 0.32, 8)
                brush.box(ink.stone, center - wide / 2 - 0.7, top + drop + 9.4, wide + 1.4, 1.1)
            }
            for side in [-1.0, 1] {
                brush.cone(ink.pale, center + side * wide * 0.4, top + 0.6, wide * 0.3, spire * 0.42)
            }
            brush.cone(brush.lit(brush.shade(ink.roof), 0.12), center, top + 0.4, wide * 0.8, spire)
            brush.line(ink.accent, 0.8, [(center, top - spire + 0.6), (center, top - spire - 2)])
        }

        private static func dome(_ brush: NativeEasternEuropeBrush) {
            let ink = brush.ink, tile = ink.roof
            brush.block(ink.pale, 137, 40, 30, 16)
            brush.panes(CGRect(x: 139.6, y: 43, width: 25, height: 11), columns: 7, rows: 1, arched: true)
            for index in 0..<7 { brush.cone(ink.pale, 138 + Double(index) * 4.7, 41, 2.6, 7) }
            func shell(_ part: Double) -> [(Double, Double)] {
                (0...10).map { step in
                    let rise = Double(step) / 10
                    return (152 + part * 13 * pow(cos(rise * .pi / 2), 0.62), 39 - 21 * rise)
                }
            }
            brush.shape(tile, shell(-1) + shell(1).reversed())
            brush.shape(brush.shade(tile), shell(0.42) + shell(1).reversed())
            for part in [-0.62, -0.2, 0.2, 0.62] { brush.line(ink.pale, 0.9, shell(part)) }
            brush.box(ink.pale, 137, 38, 30, 2)
            brush.block(ink.pale, 149.6, 13, 4.8, 6.4)
            brush.box(ink.deep, 151.2, 14.4, 1.5, 3.6)
            brush.box(ink.stone, 148.6, 18.4, 6.8, 1.3)
            brush.cone(ink.pale, 152, 13.4, 5.4, 9)
        }

        static let quay: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            for (center, tall) in [(66.0, 20.0), (190, 15), (201, 18)] {
                brush.tree(center, 107, tall * 0.62, tall)
            }
            brush.box(brush.lit(ink.stone, 0.3), 46, 105.6, 175, 2)
            brush.shape(brush.dim(ink.stone, 0.12), [(46, 107), (221, 107), (221, 119), (36, 119)])
            brush.box(ink.deep, 38, 116.2, 183, 0.9)
            for index in 0..<22 { brush.box(brush.dim(ink.stone, 0.4), 40 + Double(index) * 8.4, 117.2, 4, 1.1) }
            brush.shape(ink.ridge, [(36, 118.6), (221, 118.6), (221, 123), (30, 123)])
            for index in 0..<9 { brush.arch(ink.deep, 52 + Double(index) * 20, 123, 6, 3.4) }
            context.water(top: 122.4, from: 10, ink)
            brush.ripples([(48, 124.8, 14), (92, 126, 17), (142, 124.6, 15), (184, 126, 18)])
            context.ground(ink)
        }

        static func tram(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let brush = NativeEasternEuropeBrush(context, ink).moved(40 + 46 * travel, 0), turn = travel * 18
            brush.line(ink.deep, 0.9, [(25, 104), (20, 99.6), (28, 96)])
            brush.line(ink.deep, 1, [(23, 96), (33, 96)])
            brush.box(ink.deep, 2, 113.6, 57, 2)
            for (left, wide) in [(0.0, 19.0), (20.4, 19), (40.8, 20.6)] {
                let nose = left > 40
                brush.shape(
                    ink.accent,
                    [
                        (left, 105), (left + wide - (nose ? 4 : 0), 105), (left + wide, nose ? 109.6 : 105),
                        (left + wide, 114.4), (left, 114.4),
                    ])
                brush.box(ink.pale, left, 104, wide - (nose ? 3 : 0), 1.7)
                brush.box(brush.shade(ink.accent), left, 113, wide, 1.4)
                brush.panes(
                    CGRect(x: left + 1.6, y: 106.4, width: nose ? 11 : 15.6, height: 4), columns: nose ? 2 : 3, rows: 1)
                brush.box(ink.pale, left, 111.2, wide, 0.9)
            }
            brush.shape(ink.deep, [(55, 106.4), (57.2, 106.4), (60.4, 110.4), (55, 110.4)])
            for joint in [19.0, 39.4] { brush.box(ink.ridge, joint, 105, 1.4, 9) }
            brush.oval(ink.pale, 59.4, 111.6, 1.8, 1.8)
            for center in [6.0, 12, 27, 33, 48, 54] { brush.roller(center, 117, 1.9, turn) }
        }
    }
#endif
