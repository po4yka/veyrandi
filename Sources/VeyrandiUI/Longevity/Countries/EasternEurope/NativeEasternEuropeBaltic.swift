#if os(iOS)
    import SwiftUI

    enum NativeEstoniaScene {
        static let church: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.block(ink.pale, 154, 60, 38, 44)
            brush.shape(ink.roof, [(152, 61), (158, 46), (186, 46), (194, 61)])
            context.arches(CGRect(x: 156, y: 66, width: 36, height: 16), count: 4, ink.ridge)
            brush.block(ink.pale, 136, 52, 20, 52)
            brush.cone(ink.leaf, 146, 53, 21, 45)
            for center in [137.6, 154.4] { brush.cone(ink.leaf, center, 53, 5, 12) }
            context.arches(CGRect(x: 138, y: 57, width: 16, height: 14), count: 2, ink.deep)
            brush.block(ink.pale, 199, 52, 13, 50)
            context.arches(CGRect(x: 199, y: 57, width: 13, height: 8), count: 2, ink.deep)
            context.dome(205.5, base: 52.4, width: 14, height: 9, ink.ridge)
            brush.box(ink.pale, 203.5, 39, 4, 5)
            brush.cone(ink.ridge, 205.5, 39.6, 6, 13)
            for (left, top, width) in [
                (96.0, 78.0, 18.0), (118.0, 70.0, 18.0), (178.0, 74.0, 18.0), (206.0, 78.0, 18.0),
            ] {
                let frame = CGRect(x: left, y: top, width: width, height: 112 - top)
                context.wall(frame, ink)
                context.gable(frame, height: 12, ink.roof)
                context.windows(
                    CGRect(x: left + 2, y: top + 2, width: width - 4, height: 8), columns: 3, rows: 1, ink.deep)
            }
        }

        static let walls: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.box(ink.stone, 80, 94, 140, 24)
            brush.shape(ink.roof, [(80, 95), (84, 89), (220, 89), (220, 95)])
            for index in 0..<18 { brush.box(ink.ridge, 84 + Double(index) * 7.8, 96.4, 3, 4) }
            for (left, top, width) in [
                (70.0, 82.0, 19.0), (108.0, 74.0, 18.0), (156.0, 78.0, 20.0), (194.0, 70.0, 19.0),
            ] {
                brush.block(ink.pale, left, top, width, 118 - top)
                brush.block(ink.pale, left - 1.4, top - 2, width + 2.8, 9)
                for index in 0..<3 { brush.box(ink.deep, left + 2 + Double(index) * 6, top + 1, 2, 3.6) }
                brush.cone(ink.roof, left + width / 2, top - 1.6, width + 6, 25)
                brush.box(ink.deep, left + width * 0.36, top + 16, 2.2, 6)
            }
        }

        static let harbor: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            for (center, height) in [(97.0, 22.0), (136.0, 24.0), (146.0, 18.0), (185.0, 22.0), (217.0, 26.0)] {
                context.tree(center, base: 118, height: height, ink)
            }
            brush.land(ink.leaf, [(46, 131), (60, 119), (100, 115), (220, 114)])
            context.water(top: 119, from: 16, ink)
            context.ground(ink)
        }

        static func cog(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let brush = NativeEasternEuropeBrush(context, ink).moved(30 + 72 * travel, 128 + 0.6 * sin(travel * 18))
            brush.blob(
                ink.deep, [(-1, -13), (2, -9), (16, -7), (28, -9), (34, -13), (31, -2), (26, 0), (6, 0), (1, -3)])
            brush.box(ink.roof, -1, -15, 9, 4.4)
            brush.box(ink.pale, 3, -5.4, 27, 1.1)
            brush.box(ink.deep, 16.6, -42, 1.4, 35)
            brush.blob(
                ink.accent, [(5, -38), (17, -37), (30, -38), (29, -28), (31, -14), (18, -11.6), (4, -14), (6, -28)])
            for left in [10.6, 20.0] { brush.box(ink.pale, left, -36.4, 3.6, 22) }
            brush.shape(ink.roof, [(18, -44), (27, -42.4), (18, -40.6)])
        }
    }

    enum NativeLatviaScene {
        static let spires: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.block(ink.stone, 78, 62, 18, 68)
            context.arches(CGRect(x: 79, y: 68, width: 16, height: 14), count: 2, ink.ridge)
            for (base, width, height) in [(62.0, 15.0, 12.0), (47.0, 11.0, 9.0), (35.0, 7.4, 7.0)] {
                brush.block(ink.ridge, 87 - width / 2, base - height, width, height)
                brush.box(ink.pale, 85 - width / 2, base - 2, width + 4, 2)
                context.arches(
                    CGRect(x: 87 - width / 2, y: base - height + 1, width: width, height: height - 3), count: 2,
                    ink.pale)
                context.dome(87, base: base - height + 0.4, width: width + 1.6, height: 5, ink.ridge)
            }
            brush.cone(ink.ridge, 87, 25, 4.4, 19)
            brush.block(ink.stone, 200, 56, 20, 60)
            context.dome(210, base: 56, width: 22, height: 16, ink.ridge)
            brush.box(ink.pale, 207, 35, 6, 6)
            brush.cone(ink.ridge, 210, 35.6, 9, 16)
            for (left, top, width) in [(62.0, 100.0, 20.0), (96.0, 92.0, 20.0)] {
                let frame = CGRect(x: left, y: top, width: width, height: 130 - top)
                context.wall(frame, ink)
                context.gable(frame, height: 13, ink.roof)
                context.windows(
                    CGRect(x: left + 2, y: top + 2, width: width - 4, height: 16), columns: 3, rows: 2, ink.deep)
            }
        }

        static let guild: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            for (inset, top, height) in [
                (0.0, 66.0, 64.0), (5.0, 56.0, 12.0), (10.0, 46.0, 12.0), (15.0, 36.0, 12.0), (20.0, 26.0, 12.0),
            ] {
                let left = 114 + inset, width = 54 - inset * 2
                brush.box(ink.roof, left, top, width, height)
                brush.box(ink.pale, left - 1.4, top - 1.4, width + 2.8, 2)
                for side in [left - 1, left + width - 1] {
                    brush.shape(ink.pale, [(side, top - 1), (side + 1, top - 7), (side + 2, top - 1)])
                }
            }
            brush.shape(ink.pale, [(136, 25), (141, 15), (146, 25)])
            context.disc(CGPoint(x: 141, y: 49), 8.4, ink.pale)
            context.disc(CGPoint(x: 141, y: 49), 6.6, ink.ridge)
            context.disc(CGPoint(x: 141, y: 49), 3.4, ink.accent)
            brush.line(ink.pale, 1, [(141, 44.6), (141, 49), (144, 51)])
            for (left, top, count) in [(117.0, 69.0, 4), (117.0, 86.0, 4), (124.0, 59.0, 0)] {
                for index in 0..<count {
                    let place = left + Double(index) * 13
                    brush.box(ink.pale, place, top, 9, 12)
                    brush.box(ink.deep, place + 1.4, top + 1.6, 6.2, 9.4)
                }
            }
            brush.box(ink.pale, 114, 83, 54, 1.6)
            brush.box(ink.pale, 114, 101, 54, 1.8)
            brush.box(ink.pale, 133, 104, 16, 26)
            context.arches(CGRect(x: 132, y: 107, width: 18, height: 23), count: 1, ink.deep)
            for left in [118.0, 154.0] { brush.box(ink.pale, left, 106, 10, 14) }
            for left in [119.6, 155.6] { brush.box(ink.deep, left, 107.6, 6.8, 11) }
            brush.block(ink.pale, 171, 78, 40, 52)
            brush.shape(
                ink.pale, [(171, 78), (177, 66), (184, 62), (187, 52), (195, 52), (198, 62), (205, 66), (211, 78)])
            brush.box(ink.stone, 171, 77, 40, 1.6)
            brush.box(ink.stone, 179, 65, 24, 1.4)
            context.windows(CGRect(x: 172, y: 81, width: 38, height: 32), columns: 5, rows: 3, ink.deep)
            brush.box(ink.deep, 188, 68, 6, 7)
            context.arches(CGRect(x: 183, y: 115, width: 16, height: 15), count: 1, ink.deep)
        }

        static let square: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            for (center, height) in [(56.0, 24.0), (107.0, 28.0), (214.0, 36.0)] {
                context.tree(center, base: 130, height: height, ink)
            }
            brush.box(ink.deep, 170, 104, 1.4, 26)
            brush.box(ink.deep, 166.6, 104, 8.2, 1.2)
            for left in [165.4, 173.0] { brush.oval(ink.accent, left, 105, 3, 4) }
            context.ground(ink)
        }

        static func tram(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let brush = NativeEasternEuropeBrush(context, ink).moved(30 + 62 * travel, 129)
            brush.line(ink.deep, 1, [(22, -20), (10, -27)])
            brush.box(ink.pale, 11, -20.6, 20, 2.6)
            brush.blob(
                ink.deep, [(-2, -16.4), (2, -18.6), (21, -18.6), (40, -18.6), (44, -16.4), (40, -16), (2, -16)])
            brush.box(ink.accent, 7, -16.4, 28, 13.4)
            brush.box(ink.pale, 7, -8, 28, 1.4)
            for index in 0..<4 { brush.box(ink.deep, 9 + Double(index) * 6.4, -15, 4.6, 5.6) }
            brush.box(ink.accent, 0, -8.6, 7, 5.6)
            brush.box(ink.accent, 35, -8.6, 7, 5.6)
            for left in [0.0, 41.0] { brush.box(ink.deep, left, -16.4, 1, 8) }
            brush.box(ink.deep, -1, -3.4, 44, 1.2)
            for left in [11.0, 26.0] { brush.oval(ink.deep, left, -4.4, 4.6, 4.6) }
        }
    }
#endif
