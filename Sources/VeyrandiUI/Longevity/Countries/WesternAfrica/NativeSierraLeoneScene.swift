#if os(iOS)
    import SwiftUI

    enum NativeSierraLeoneScene {
        static let hills: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.slope,
                [(48, 142), (70, 108), (90, 88), (112, 78), (136, 84), (160, 72), (190, 64), (236, 70), (236, 142)])
            context.westAfricaCurve(ink.mid, [(70, 142), (100, 110), (136, 102), (180, 94), (236, 88), (236, 142)])
        }

        static let cottonTree: NativeCountryDrawing = { context, ink in
            for (left, top, width) in [
                (112.0, 32.0, 40.0), (134.0, 18.0, 44.0), (166.0, 12.0, 46.0), (190.0, 24.0, 44.0),
            ] {
                context.westAfricaOval(ink.westAfricaForest, left, top, width, width * 0.7)
            }
            for points in [
                [(172.0, 84.0), (158.0, 62.0), (138.0, 50.0)], [(176.0, 82.0), (172.0, 56.0), (162.0, 34.0)],
                [(182.0, 82.0), (188.0, 56.0), (190.0, 32.0)], [(186.0, 84.0), (202.0, 64.0), (216.0, 50.0)],
            ] {
                context.westAfricaLine(ink.stone, 5, points)
            }
            context.westAfricaCurve(
                ink.stone,
                [
                    (146, 134), (160, 120), (166, 100), (167, 78), (178, 72), (191, 78), (193, 100), (200, 120),
                    (214, 134), (180, 134),
                ])
            context.westAfricaCurve(
                ink.mid, [(184, 73), (191, 78), (193, 100), (200, 120), (214, 134), (194, 134), (186, 112), (183, 92)])
            for points in [
                [(170.0, 98.0), (167.0, 116.0), (158.0, 130.0)], [(177.0, 100.0), (177.0, 116.0), (174.0, 130.0)],
            ] {
                context.westAfricaLine(ink.mid, 1.8, points)
            }
            for (left, top, width) in [
                (104.0, 44.0, 32.0), (124.0, 34.0, 32.0), (146.0, 24.0, 34.0), (174.0, 26.0, 36.0), (198.0, 38.0, 32.0),
                (152.0, 42.0, 24.0), (184.0, 46.0, 24.0),
            ] {
                context.westAfricaOval(ink.leaf, left, top, width, width * 0.56)
            }
        }

        static let houses: NativeCountryDrawing = { context, ink in
            boardHouse(context, ink, CGRect(x: 128, y: 86, width: 30, height: 32), paint: ink.haze)
            boardHouse(context, ink, CGRect(x: 92, y: 80, width: 32, height: 38), paint: ink.westAfricaClay)
            for (left, width) in [(154.0, 13.0), (202.0, 16.0)] {
                context.westAfricaOval(ink.leaf, left, 130 - width * 0.7, width, width)
            }
            context.ground(ink)
        }

        private static func boardHouse(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect, paint: Color
        ) {
            let left = frame.minX, top = frame.minY, width = frame.width, base = frame.maxY
            context.westAfricaBox(ink.stone, left + 1, base, width - 2, 129 - base)
            for block in 0..<4 { context.westAfricaBox(ink.mid, left + 3 + Double(block) * 7, base + 4, 4, 1.2) }
            context.fill(Path(frame), with: .color(paint))
            for board in 1..<Int(frame.height / 3.4) {
                context.westAfricaBox(ink.stone, left, top + Double(board) * 3.4, width, 0.7)
            }
            context.westAfricaBox(ink.pale, left - 1.4, top + frame.height * 0.48, width + 2.8, 1.8)
            for (row, count) in [(top + 4, 3), (top + frame.height * 0.6, 3)] {
                for column in 0..<count {
                    let start = left + 3 + Double(column) * (width - 3) / 3
                    context.westAfricaBox(ink.pale, start - 1.6, row - 1, 7.6, 11)
                    context.westAfricaBox(ink.deep, start, row, 4.4, 9)
                }
            }
            context.westAfricaShape(
                ink.ridge,
                [(left - 3, top), (left + 5, top - 12), (left + width - 5, top - 12), (left + width + 3, top)])
            let middle = left + width / 2
            context.westAfricaBox(paint, middle - 4.4, top - 9, 8.8, 8)
            context.westAfricaBox(ink.deep, middle - 2, top - 7, 4, 5)
            context.westAfricaShape(ink.roof, [(middle - 6.4, top - 9), (middle, top - 15), (middle + 6.4, top - 9)])
        }

        static func keke(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let local = context.westAfricaLocal(28 + 38 * travel, 129 + 0.4 * sin(travel * 20 * .pi))
            local.westAfricaShape(
                ink.deep,
                [(0, -11), (1.4, -21), (4, -22.6), (20, -22.6), (27, -12), (25, -11), (19, -20), (3.4, -20), (3, -11)])
            local.westAfricaBox(ink.stone, 5, -14.6, 6, 6)
            local.westAfricaShape(
                ink.accent,
                [
                    (-0.6, -4), (-0.6, -12), (11, -12), (12.4, -6.6), (17, -6.6), (20, -13.4), (26, -13), (29.4, -6),
                    (28, -4),
                ])
            local.westAfricaBox(ink.roof, -0.6, -8.4, 12, 1.8)
            local.westAfricaBox(ink.pale, 26, -10.4, 2.4, 2.2)
            for wheel in [5.0, 25.4] {
                local.disc(CGPoint(x: wheel, y: -3), 3, ink.deep)
                local.disc(CGPoint(x: wheel, y: -3), 1.2, ink.stone)
            }
        }
    }
#endif
