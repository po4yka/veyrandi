#if os(iOS)
    import SwiftUI

    enum NativeLatviaScene {
        static let steeple: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.fluff(112, 14, 26)
            brush.block(brush.lit(brush.brick, 0.2), 76, 62, 17, 50)
            for left in [79.0, 85.4] { brush.arch(ink.deep, left + 1.6, 82, 3.2, 14) }
            brush.box(ink.pale, 74.8, 60.4, 19.4, 2)
            brush.oval(ink.deep, 80, 50.6, 9, 9)
            brush.block(ink.ridge, 77, 47, 15, 13.6)
            brush.oval(ink.pale, 80.6, 50, 7.6, 7.6)
            brush.line(ink.deep, 0.8, [(84.4, 51.4), (84.4, 53.8), (86, 55)])
            for (top, wide) in [(47.0, 15.0), (32.6, 10), (21.6, 6.4)] {
                brush.context.dome(84.5, base: top, width: wide + 2, height: wide * 0.36, ink.leaf)
                brush.box(brush.shade(ink.leaf), 84.5 - wide / 2 - 1.4, top - 0.8, wide + 2.8, 1.4)
            }
            for (top, wide, tall) in [(34.0, 8.0, 8.6), (23, 5, 7)] {
                brush.block(ink.ridge, 84.5 - wide / 2, top, wide, tall)
                brush.panes(
                    CGRect(x: 84.5 - wide * 0.36, y: top + 1.4, width: wide * 0.72, height: tall - 3), columns: 3,
                    rows: 1, arched: true, ink.haze)
            }
            brush.cone(ink.leaf, 84.5, 20.4, 5.4, 13)
            brush.line(ink.accent, 0.9, [(84.5, 8), (84.5, 4.4)])
            brush.house(CGRect(x: 54, y: 90, width: 26, height: 21), roof: 14, columns: 4, rows: 2)
            brush.house(CGRect(x: 204, y: 74, width: 22, height: 37), roof: 14, columns: 4, rows: 3, brush.sand)
        }

        static let guild: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            schwab(brush)
            blackheads(brush)
        }

        private static func gable(
            _ brush: NativeEasternEuropeBrush, _ center: Double, _ tiers: [(Double, Double, Double)]
        ) {
            let ink = brush.ink
            for (half, top, base) in tiers {
                brush.block(brush.brick, center - half, top, half * 2, base - top + 0.4)
                for side in [-1.0, 1.0] {
                    let edge = center + side * half
                    brush.oval(side < 0 ? ink.pale : ink.stone, edge - 2.2, base - 4.4, 4.4, 4.4)
                    brush.oval(brush.brick, edge - side * 0.4 - 1, base - 3.2, 2, 2)
                    brush.box(ink.pale, edge - 0.8, top - 3.4, 1.6, 4)
                    brush.oval(ink.pale, edge - 1.2, top - 5, 2.4, 2.4)
                }
                brush.box(ink.pale, center - half - 1, top - 0.6, half * 2 + 2, 1.5)
            }
        }

        private static func blackheads(_ brush: NativeEasternEuropeBrush) {
            let ink = brush.ink, brick = brush.brick
            gable(brush, 178, [(21, 51, 60), (16, 42, 51), (10.4, 33, 42), (5, 26, 33)])
            brush.shape(ink.pale, [(172, 26), (178, 18), (184, 26)])
            brush.line(ink.accent, 0.9, [(178, 18), (178, 9)])
            brush.oval(ink.accent, 176.4, 9.4, 3.2, 3.2)
            brush.block(brick, 152, 60, 52, 51)
            for index in 0..<4 {
                let center = 159.4 + Double(index) * 12.4
                brush.arch(ink.pale, center, 83, 9.4, index == 0 || index == 3 ? 29 : 40)
                brush.arch(brush.shade(brick), center, 83, 7, index == 0 || index == 3 ? 27 : 38)
                brush.panes(CGRect(x: center - 2, y: 60, width: 4, height: 7), columns: 2, rows: 1, arched: true)
                brush.panes(CGRect(x: center - 2, y: 70.6, width: 4, height: 7), columns: 2, rows: 1, arched: true)
                brush.box(ink.pale, center + 5.6, 63, 1.3, 14)
                brush.shape(
                    ink.pale, [(center + 4.6, 79.6), (center + 6.2, 76.8), (center + 7.8, 79.6), (center + 6.2, 82)])
            }
            brush.oval(ink.pale, 172.6, 44.6, 10.8, 10.8)
            brush.oval(ink.mid, 173.8, 45.8, 8.4, 8.4)
            brush.line(ink.accent, 0.9, [(178, 47.4), (178, 50), (180.2, 51.4)])
            brush.box(ink.pale, 151, 83, 54, 2)
            brush.box(ink.mid, 151.8, 85, 52.4, 2)
            brush.panes(CGRect(x: 155, y: 88.6, width: 46, height: 8), columns: 7, rows: 1, arched: true, ink.pale)
            brush.panes(CGRect(x: 155.6, y: 89.6, width: 44.8, height: 7), columns: 14, rows: 1)
            brush.box(ink.pale, 151, 98, 54, 1.6)
            for center in [158.0, 166, 190, 198] { brush.arch(ink.deep, center, 111, 4.6, 9) }
            brush.box(ink.pale, 171, 94, 14, 17)
            brush.shape(ink.pale, [(169.4, 94), (178, 88.4), (186.6, 94)])
            brush.arch(ink.deep, 178, 111, 7, 13)
        }

        private static func schwab(_ brush: NativeEasternEuropeBrush) {
            let ink = brush.ink, brick = brush.brick
            gable(brush, 126, [(19, 63, 73), (13.6, 54, 63), (8, 46, 54)])
            brush.shape(ink.pale, [(120, 46), (126, 39), (132, 46)])
            brush.line(ink.accent, 0.9, [(126, 39), (126, 34)])
            brush.block(brick, 103, 73, 46, 38)
            brush.panes(CGRect(x: 121, y: 48, width: 10, height: 5), columns: 2, rows: 1)
            brush.panes(CGRect(x: 116, y: 56.6, width: 20, height: 5), columns: 4, rows: 1)
            brush.panes(CGRect(x: 111, y: 66, width: 30, height: 5), columns: 5, rows: 1)
            for top in [77.0, 88] {
                brush.panes(CGRect(x: 105.6, y: top - 1, width: 40.6, height: 8), columns: 5, rows: 1, ink.pale)
                brush.panes(CGRect(x: 106.6, y: top, width: 38.6, height: 6), columns: 5, rows: 1)
            }
            for top in [73.0, 85.4, 97] { brush.box(ink.pale, 102, top - 0.8, 48, 1.5) }
            for center in [109.0, 118, 134.4, 143] { brush.arch(ink.deep, center, 111, 5, 10) }
            brush.box(ink.pale, 122, 100, 8.6, 11)
            brush.arch(ink.deep, 126.3, 111, 5.4, 9.4)
            brush.shape(ink.pale, [(120.6, 100.4), (126.3, 96), (132, 100.4)])
        }

        static let square: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.shape(ink.stone, [(48, 111), (221, 111), (221, 130), (30, 130)])
            brush.shape(brush.lit(ink.stone, 0.4), [(48, 111), (221, 111), (221, 113), (45.8, 113)])
            for (left, top) in [
                (58.0, 116.0), (84, 117), (112, 116), (140, 117), (168, 116), (194, 117), (206, 121), (180, 121),
            ] {
                brush.box(brush.dim(ink.stone, 0.18), left, top, 8, 1.1)
            }
            brush.box(brush.shade(ink.stone), 34, 126.4, 187, 2.6)
            brush.box(ink.deep, 34.6, 126.8, 186, 0.9)
            context.ground(ink)
        }

        static func tram(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let brush = NativeEasternEuropeBrush(context, ink).moved(36 + 40 * travel, sin(travel * 34) * 0.2)
            let turn = travel * 17
            brush.line(ink.deep, 0.9, [(25, 105), (17, 97.4), (21, 97.4)])
            brush.line(ink.deep, 0.9, [(12, 97.4), (22, 97.4)])
            brush.box(ink.pale, 11, 104.2, 27, 2.6)
            brush.panes(CGRect(x: 13, y: 104.8, width: 23, height: 1.4), columns: 7, rows: 1)
            brush.shape(ink.ridge, [(-1, 109), (3, 106.4), (46, 106.4), (50, 109)])
            brush.box(ink.ridge, 0.6, 122, 47.8, 2.2)
            brush.box(ink.accent, 9, 109, 31, 14)
            brush.box(ink.pale, 9, 109, 31, 7)
            brush.panes(CGRect(x: 10.6, y: 110, width: 27.8, height: 5), columns: 6, rows: 1)
            brush.box(brush.shade(ink.accent), 9, 120.6, 31, 1.2)
            for left in [0.6, 40.0] {
                brush.box(ink.accent, left, 116, 8.4, 7)
                brush.box(brush.shade(ink.accent), left, 120.6, 8.4, 1.2)
                for post in [0.0, 3.7, 7.4] { brush.box(ink.roof, left + post, 109, 1.1, 7.4) }
            }
            brush.oval(ink.pale, 46.6, 117.4, 2.4, 2.4)
            for center in [14.0, 21.6, 28.4, 36] { brush.roller(center, 127.2, 2.6, turn) }
            brush.box(ink.deep, 11, 122.8, 28, 1.2)
        }
    }
#endif
