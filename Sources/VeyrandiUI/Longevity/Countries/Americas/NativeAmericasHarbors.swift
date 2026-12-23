#if os(iOS)
    import SwiftUI

    enum NativeGuyanaScene {
        static let trees: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 196, y: 36), radius: 13, ink)
            context.americasCanopy(
                ink.slope,
                [(60, 106, 16), (74, 100, 20), (92, 92, 24), (112, 88, 24), (180, 70, 30), (206, 66, 34)], floor: 114)
            for (center, height, lean) in [(84.0, 44.0, -3.0), (96.0, 54.0, 3.0)] {
                context.palm(center, base: 114, height: height, lean: lean, ink)
            }
        }

        static let market: NativeCountryDrawing = { context, ink in
            for (left, top, width) in [(102.0, 84.0, 30.0), (156.0, 82.0, 33.0), (189.0, 82.0, 33.0)] {
                context.americasBox(ink.pale, left, top, width, 114 - top)
                context.americasShape(
                    ink.roof, [(left - 2, top + 1), (left + width / 2, top - 22), (left + width + 2, top + 1)])
                context.americasShape(
                    ink.pale, [(left + 3.6, top + 1), (left + width / 2, top - 16.4), (left + width - 3.6, top + 1)])
                context.americasBox(ink.roof, left, top, width, 2)
                context.disc(CGPoint(x: left + width / 2, y: top - 6), 3.2, ink.ridge)
                context.windows(
                    CGRect(x: left + 1, y: top + 4, width: width - 2, height: 9), columns: 5, rows: 1, ink.ridge)
                context.arches(CGRect(x: left + 1, y: top + 16, width: width - 2, height: 14), count: 3, ink.deep)
            }
            context.americasBox(ink.pale, 131, 46, 26, 68)
            context.americasBox(ink.stone, 148, 46, 9, 68)
            for step in 0..<4 {
                let top = 56 + Double(step) * 13
                context.americasBox(ink.mid, 131, top, 26, 1.2)
                context.windows(CGRect(x: 134, y: top + 2, width: 20, height: 9), columns: 3, rows: 1, ink.ridge)
            }
            context.americasBox(ink.roof, 128, 44, 32, 3)
            context.americasBox(ink.pale, 133, 30, 22, 14)
            context.americasBox(ink.stone, 148, 30, 7, 14)
            context.disc(CGPoint(x: 144, y: 37), 5.4, ink.deep)
            context.disc(CGPoint(x: 144, y: 37), 4.2, ink.pale)
            context.americasLine(ink.deep, 0.9, [(144, 34), (144, 37), (146.4, 38)])
            for center in [130.0, 158] {
                context.americasShape(ink.roof, [(center - 2.4, 44), (center, 33), (center + 2.4, 44)])
            }
            context.americasShape(ink.roof, [(129, 31), (138, 17), (150, 17), (159, 31)])
            context.americasShape(ink.roof.mix(with: ink.deep, by: 0.25), [(148, 31), (147, 17), (150, 17), (159, 31)])
            context.americasBox(ink.pale, 139.6, 12, 8.8, 5)
            context.americasShape(ink.roof, [(138, 12), (144, 6), (150, 12)])
        }

        static let wharf: NativeCountryDrawing = { context, ink in
            context.water(top: 116, from: 22, ink)
            for step in 0..<10 { context.americasBox(ink.deep, 84 + Double(step) * 14.4, 112, 2, 12) }
            context.americasBox(ink.ridge, 78, 112, 142, 3.4)
            context.americasBox(ink.pale, 78, 111, 142, 1.4)
            for left in [86.0, 118, 176, 208] {
                context.americasBox(ink.deep, left, 98, 1, 13)
                context.disc(CGPoint(x: left + 0.5, y: 97.4), 1.8, ink.accent)
            }
            context.ground(ink)
        }

        static func riverTaxi(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let boat = context.americasPlaced(CGPoint(x: 38 + 60 * travel, y: 127))
            for post in [6.0, 17, 28] { boat.americasBox(ink.deep, post, -17, 1, 11) }
            boat.americasShape(ink.leaf, [(3, -17), (6, -20), (30, -20), (33, -17)])
            boat.americasShape(ink.pale, [(31, -8), (36, -13), (37, -13), (36, -8)])
            boat.americasShape(ink.accent, [(0, -9), (34, -9), (52, -13), (43, 0), (4, 0)])
            boat.americasShape(ink.pale, [(0.6, -7), (36, -7), (48.4, -9.4), (47, -7.2), (36, -4.8), (1.2, -4.8)])
            boat.americasBox(ink.ridge, -4, -12, 5, 7)
        }
    }

    enum NativeNicaraguaScene {
        static let ometepe: NativeCountryDrawing = { context, ink in
            context.fill(cone, with: .color(ink.slope))
            var shade = context
            shade.clip(to: cone)
            shade.americasShape(
                ink.mid,
                [
                    (127, 10), (131, 24), (125, 42), (134, 62), (127, 84), (136, 112), (230, 112), (230, 10),
                ])
            context.americasLand(
                ink.ridge, [(150, 112), (168, 94), (182, 70), (194, 58), (206, 56), (220, 66)], floor: 112)
            context.americasPill(ink.pale, 104, 34, 40, 6)
            context.americasPill(ink.pale, 116, 29, 34, 7)
            context.americasPill(ink.pale, 176, 66, 40, 5)
        }

        private static let cone = Path { path in
            path.move(to: CGPoint(x: 34, y: 112))
            path.addCurve(
                to: CGPoint(x: 120, y: 14), control1: CGPoint(x: 78, y: 92), control2: CGPoint(x: 100, y: 48))
            path.addLine(to: CGPoint(x: 126, y: 16))
            path.addLine(to: CGPoint(x: 133, y: 13))
            path.addCurve(
                to: CGPoint(x: 220, y: 112), control1: CGPoint(x: 153, y: 48), control2: CGPoint(x: 176, y: 92))
            path.closeSubpath()
        }

        static let village: NativeCountryDrawing = { context, ink in
            context.americasCanopy(
                ink.leaf,
                [
                    (58, 107, 14), (70, 104, 16), (84, 101, 18), (100, 103, 16), (114, 100, 18), (176, 98, 20),
                    (170, 104, 16),
                    (194, 96, 22), (214, 94, 24),
                ], floor: 113)
            for (left, top, width) in [(122.0, 102.0, 14.0), (160.0, 101.0, 15.0)] {
                context.wall(CGRect(x: left, y: top, width: width, height: 11), ink)
                context.gable(CGRect(x: left, y: top, width: width, height: 11), height: 6, ink.roof)
                context.americasBox(ink.deep, left + 4, top + 4, 3, 7)
            }
            context.wall(CGRect(x: 139, y: 94, width: 18, height: 19), ink)
            for left in [138.0, 152] {
                context.americasBox(ink.pale, left, 86, 6, 27)
                context.americasBox(ink.stone, left + 4, 86, 2, 27)
                context.dome(left + 3, base: 86, width: 7, height: 6, ink.roof)
                context.americasBox(ink.deep, left + 2, 89, 2, 4)
            }
            context.arches(CGRect(x: 144, y: 102, width: 8, height: 11), count: 1, ink.deep)
        }

        static let lake: NativeCountryDrawing = { context, ink in
            context.water(top: 112, from: 22, ink)
            context.americasLand(ink.deep, [(160, 130), (170, 121), (192, 118), (220, 117)], floor: 130)
            context.palm(204, base: 119, height: 46, lean: 6, ink)
            context.palm(176, base: 121, height: 30, lean: -5, ink)
            for post in [184.0, 197] { context.americasBox(ink.pale, post, 106, 1.6, 14) }
            context.americasShape(
                ink.accent.mix(with: ink.deep, by: 0.3), [(178, 109), (191, 97), (204, 109)])
            context.americasShape(ink.accent.mix(with: ink.pale, by: 0.3), [(178, 109), (191, 97), (191, 109)])
            context.ground(ink)
        }

        static func ferry(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeCountryTraffic.boat(&context, ink, CGPoint(x: 44 + 66 * travel, y: 126))
        }
    }

    enum NativePanamaScene {
        static let hills: NativeCountryDrawing = { context, ink in
            context.americasLand(
                ink.slope, [(34, 118), (60, 98), (92, 76), (118, 70), (144, 60), (178, 48), (220, 54)], floor: 118)
            context.americasCanopy(
                ink.leaf,
                [
                    (66, 106, 16), (80, 98, 20), (98, 90, 24), (118, 84, 24), (140, 78, 26), (214, 68, 30),
                ], floor: 118)
        }

        static let lock: NativeCountryDrawing = { context, ink in
            let front = CGRect(x: 140, y: 54, width: 72, height: 34)
            context.wall(front, ink)
            context.hip(front, height: 11, ink.roof)
            context.wall(CGRect(x: 162, y: 36, width: 28, height: 52), ink)
            context.hip(CGRect(x: 162, y: 36, width: 28, height: 52), height: 11, ink.roof)
            context.windows(CGRect(x: 142, y: 57, width: 19, height: 28), columns: 3, rows: 3, ink.ridge)
            context.windows(CGRect(x: 164, y: 39, width: 24, height: 46), columns: 4, rows: 4, ink.ridge)
            context.windows(CGRect(x: 191, y: 57, width: 19, height: 28), columns: 3, rows: 3, ink.ridge)
            context.americasBox(ink.pale, 138, 69, 76, 1.8)
            context.americasShape(ink.stone, [(84, 132), (92, 87), (220, 87), (220, 132)])
            context.americasBox(ink.pale, 91, 86, 129, 3)
            for step in 0..<9 { context.americasBox(ink.mid, 98 + Double(step) * 13.6, 93, 1.4, 32) }
            for left in [102.0, 130, 208] {
                context.americasBox(ink.deep, left, 62, 1.2, 25)
                context.americasBox(ink.deep, left - 4, 62, 9.2, 1.4)
                context.americasOval(ink.accent, left - 5, 62.6, 3.4, 2.6)
                context.americasOval(ink.accent, left + 2.8, 62.6, 3.4, 2.6)
            }
        }

        static let gates: NativeCountryDrawing = { context, ink in
            context.water(top: 118, from: 16, ink)
            context.americasBox(ink.mid, 204, 98, 16, 32)
            context.americasBox(ink.pale, 206, 101, 10, 0.9)
            for (left, color) in [(190.0, ink.ridge), (198.0, ink.deep)] {
                context.americasBox(color, left, 80, 8, 50)
                for step in 0..<6 { context.americasBox(ink.slope, left, 84 + Double(step) * 7.4, 8, 1.2) }
            }
            context.americasBox(ink.roof, 188, 78, 20, 2.4)
            context.ground(ink)
        }

        static func ship(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let ship = context.americasPlaced(CGPoint(x: 26 + 72 * travel, y: 125))
            ship.americasBox(ink.pale, 5, -38, 11, 24)
            ship.americasBox(ink.stone, 12, -38, 4, 24)
            ship.americasBox(ink.deep, 4, -36, 14, 2.6)
            ship.americasBox(ink.accent, 6, -44, 5, 6)
            for column in 0..<6 {
                let palette = [ink.roof, ink.leaf, ink.pale, ink.accent, ink.mid]
                for row in 0..<(column == 5 ? 2 : 3 + column % 2) {
                    ship.americasBox(
                        palette[(column * 2 + row * 3) % 5], 19 + Double(column) * 9.4, -20 - Double(row) * 5.6, 8.8, 5)
                }
            }
            ship.americasShape(ink.ridge, [(0, -15), (78, -15), (88, -18), (81, 0), (4, 0)])
            ship.americasShape(ink.roof, [(2.6, -4.6), (83, -4.6), (81, 0), (4, 0)])
            ship.americasBox(ink.pale, 2, -12.6, 78, 1)
        }
    }
#endif
