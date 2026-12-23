#if os(iOS)
    import SwiftUI

    enum NativeGabonScene {
        static let hills: NativeCountryDrawing = { context, ink in
            context.cloud(92, 30, width: 34, ink)
            context.cloud(186, 14, width: 30, ink)
            context.westAfricaCurve(
                ink.slope,
                [(70, 140), (104, 92), (128, 58), (152, 40), (176, 38), (198, 52), (222, 74), (240, 90), (240, 142)])
            for points in [
                [(128.0, 62.0), (124.0, 80.0), (110.0, 104.0), (134.0, 104.0), (134.0, 80.0)],
                [(160.0, 42.0), (154.0, 60.0), (150.0, 84.0), (170.0, 86.0), (166.0, 60.0)],
                [(196.0, 54.0), (190.0, 70.0), (194.0, 92.0), (214.0, 92.0), (204.0, 70.0)],
            ] {
                context.westAfricaCurve(ink.mid, points)
            }
            context.westAfricaCurve(
                ink.westAfricaMeadow, [(48, 140), (76, 106), (106, 88), (136, 86), (164, 96), (190, 112), (220, 140)])
            for (left, top, width) in [
                (88.0, 90.0, 15.0), (98.0, 86.0, 17.0), (110.0, 90.0, 15.0), (72.0, 104.0, 12.0), (80.0, 101.0, 13.0),
            ] {
                context.westAfricaOval(ink.westAfricaForest, left, top, width, width * 0.8)
            }
        }

        static let river: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.westAfricaMeadow, [(128, 140), (158, 104), (188, 88), (212, 84), (238, 88), (238, 140)])
            for (left, top, width) in [
                (146.0, 98.0, 18.0), (158.0, 90.0, 20.0), (172.0, 84.0, 22.0), (190.0, 78.0, 24.0), (206.0, 76.0, 24.0),
            ] {
                context.westAfricaOval(ink.westAfricaForest, left, top, width, width)
            }
            context.westAfricaShape(ink.mid, [(30, 132), (52, 112), (90, 108), (150, 110), (220, 106), (220, 132)])
            for (left, top, width) in [
                (64.0, 113.0, 9.0), (92.0, 110.6, 12.0), (118.0, 113.0, 10.0), (150.0, 112.0, 13.0),
            ] {
                context.westAfricaBox(ink.pale, left - 5, top + 2.6, width + 10, 1.2)
                context.westAfricaCurve(
                    ink.deep,
                    [
                        (left, top + 3), (left + width * 0.3, top - 1), (left + width * 0.7, top),
                        (left + width, top + 3),
                    ])
            }
        }

        static let railway: NativeCountryDrawing = { context, ink in
            for (center, top, width) in [(178.0, 50.0, 30.0), (204.0, 30.0, 40.0)] {
                context.westAfricaShape(
                    ink.westAfricaThatch,
                    [(center - 1.4, top + 8), (center + 1.4, top + 8), (center + 2.6, 122), (center - 2.6, 122)])
                context.westAfricaLine(
                    ink.westAfricaThatch, 1.4, [(center, top + 24), (center - width * 0.3, top + 11)])
                context.westAfricaLine(
                    ink.westAfricaThatch, 1.4, [(center, top + 28), (center + width * 0.3, top + 12)])
                for (across, down, share) in [(-0.54, 0.16, 0.6), (-0.04, 0.2, 0.58), (-0.32, 0.0, 0.62)] {
                    context.westAfricaOval(
                        ink.leaf, center + width * across, top + width * down, width * share, width * 0.36)
                }
            }
            context.westAfricaShape(ink.ridge, [(14, 132), (30, 120), (220, 120), (220, 132)])
            context.westAfricaBox(ink.stone, 28, 119, 192, 1.8)
            for index in 0..<4 {
                context.disc(CGPoint(x: 62 + Double(index) * 44, y: 129), 4.4, ink.deep)
            }
            context.ground(ink)
        }

        static func train(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let local = context.westAfricaLocal(26 + 56 * travel, 119)
            for car in 0..<3 {
                let left = Double(car) * 25
                local.westAfricaBox(ink.deep, left + 23, -3.6, 3, 1.4)
                local.westAfricaShape(
                    ink.pale,
                    [
                        (left, -2.4), (left, -12.6), (left + 1.6, -14), (left + 22.4, -14), (left + 24, -12.6),
                        (left + 24, -2.4),
                    ])
                local.westAfricaBox(ink.accent, left, -6, 24, 2.2)
                local.windows(CGRect(x: left + 1, y: -13, width: 22, height: 6.4), columns: 5, rows: 1, ink.deep)
                for wheel in [4.0, 7.6, 16.4, 20.0] { local.disc(CGPoint(x: left + wheel, y: -1.4), 1.4, ink.deep) }
            }
            local.westAfricaShape(
                ink.accent, [(75, -2.4), (75, -15.4), (95, -15.4), (97, -9.4), (102, -8.6), (103, -2.4)])
            local.westAfricaBox(ink.roof, 75, -6, 27.8, 3.6)
            local.westAfricaShape(ink.deep, [(89, -13.6), (94, -13.6), (95.2, -9.4), (89, -9.4)])
            for vent in 0..<4 { local.westAfricaBox(ink.deep, 77 + Double(vent) * 2.6, -13, 1.2, 5) }
            for wheel in [79.0, 83.0, 94.0, 98.0] { local.disc(CGPoint(x: wheel, y: -1.4), 1.5, ink.deep) }
        }
    }
#endif
