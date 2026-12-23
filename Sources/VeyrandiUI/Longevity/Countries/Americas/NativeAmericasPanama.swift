#if os(iOS)
    import SwiftUI

    enum NativePanamaScene {
        static let hills: NativeCountryDrawing = { context, ink in
            context.americasCloud(ink.haze, 184, base: 30, width: 32)
            context.americasLand(
                ink.slope,
                [(22, 132), (44, 104), (62, 88), (84, 73), (108, 80), (140, 60), (176, 52), (206, 62), (224, 58)])
            context.americasFoliage(
                ink.leaf, ink.americasLeafShade,
                [
                    (62, 93, 14), (74, 88, 17), (90, 85, 18), (106, 87, 18), (120, 84, 18), (190, 80, 22),
                    (208, 76, 24),
                ], floor: 104)
        }

        static let controlHouse: NativeCountryDrawing = { context, ink in
            mast(&context, ink, center: 90)
            context.americasBox(ink.pale, 114, 60, 54, 41)
            context.americasBox(ink.stone, 168, 60, 24, 41)
            context.americasBox(ink.slope, 113, 75.6, 80, 1.4)
            context.americasBox(ink.mid, 113, 96, 80, 5)
            context.windows(CGRect(x: 118, y: 66.6, width: 47, height: 5), columns: 8, rows: 1, ink.ridge)
            context.windows(CGRect(x: 171, y: 66.6, width: 18, height: 5), columns: 3, rows: 1, ink.ridge)
            context.arches(CGRect(x: 119, y: 79, width: 15, height: 22), count: 1, ink.slope)
            context.arches(CGRect(x: 120.8, y: 81, width: 11.4, height: 20), count: 1, ink.deep)
            context.arches(CGRect(x: 141, y: 82, width: 22, height: 12), count: 3, ink.ridge)
            context.arches(CGRect(x: 172, y: 81, width: 15, height: 20), count: 1, ink.ridge)
            context.americasBox(ink.stone, 112, 50, 57, 9.4)
            context.americasBox(ink.slope, 169, 50, 25, 9.4)
            context.americasBox(ink.ridge, 112, 51.6, 82, 5)
            for index in 0...15 { context.americasBox(ink.pale, 112 + Double(index) * 5.4, 51.6, 1.2, 5) }
            context.americasBox(ink.pale, 111, 58.6, 84, 1.8)
            roof(&context, ink, frame: CGRect(x: 108, y: 42, width: 90, height: 8.6), inset: 24)
            context.americasBox(ink.pale, 138, 37.4, 30, 5)
            context.windows(CGRect(x: 139, y: 38, width: 28, height: 3.4), columns: 6, rows: 1, ink.ridge)
            roof(&context, ink, frame: CGRect(x: 136, y: 33.4, width: 34, height: 4.6), inset: 9)
            context.americasBox(ink.pale, 147.6, 29.6, 10.8, 4.2)
            context.windows(CGRect(x: 148.2, y: 30.2, width: 9.6, height: 2.8), columns: 2, rows: 1, ink.ridge)
            roof(&context, ink, frame: CGRect(x: 146.4, y: 26.6, width: 13.2, height: 3.2), inset: 4)
            context.americasLine(ink.ridge, 1, [(153, 26.6), (153, 17)])
        }

        static let lock: NativeCountryDrawing = { context, ink in
            context.americasShape(ink.mid, [(20, 132), (34, 112), (220, 112), (220, 132)])
            context.americasShape(ink.stone, [(38, 113), (50, 100), (220, 100), (220, 113)])
            context.americasShape(ink.slope, [(42, 109), (47.4, 103), (220, 103), (220, 113), (38, 113)])
            for left in stride(from: 58.0, through: 178, by: 15) { context.americasBox(ink.mid, left, 103, 0.9, 10) }
            context.americasBox(ink.ridge, 49, 99.2, 171, 1.4)
            context.americasRipples(ink.pale, [(40, 118, 14), (150, 119, 18), (128, 125, 16), (74, 126, 12)])
            mast(&context, ink, center: 206)
            gate(&context, ink, near: 178, far: 199, drop: 5)
            gate(&context, ink, near: 220, far: 199, drop: 5)
            context.americasShape(
                ink.pale, [(176, 90), (199, 85), (222, 90), (222, 91.4), (199, 86.4), (176, 91.4)])
            context.americasLine(ink.stone, 0.8, [(177, 85.6), (199, 80.6), (220, 85.6)])
            for (left, top) in [(177.0, 85.6), (184.0, 84), (191.6, 82.2), (199.0, 80.6), (206.6, 82.2), (214.0, 84)] {
                context.americasBox(ink.stone, left - 0.4, top, 0.9, 5.4)
            }
            context.ground(ink)
        }

        private static func roof(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, frame: CGRect, inset: Double
        ) {
            let left = frame.minX, right = frame.maxX, top = frame.minY, base = frame.maxY
            let break1 = left + frame.width * 0.66
            context.americasShape(ink.roof, [(left, base), (left + inset, top), (right - inset, top), (right, base)])
            context.americasShape(
                ink.americasSandShade,
                [(break1, base), (right - inset - frame.width * 0.06, top), (right - inset, top), (right, base)])
            context.americasBox(ink.americasSandShade, left, base - 0.4, frame.width, 1.4)
        }

        private static func mast(_ context: inout GraphicsContext, _ ink: NativeCountryInk, center: Double) {
            context.americasBox(ink.ridge, center - 0.7, 45, 1.4, 56)
            context.americasBox(ink.ridge, center - 5, 47, 10, 1.2)
            for left in [-5.6, -1.4, 2.8] { context.americasBox(ink.accent, center + left, 44.6, 2.8, 2.4) }
        }

        private static func gate(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, near: Double, far: Double, drop: Double
        ) {
            let span = far - near, side = near < far ? ink.mid : ink.ridge
            context.americasShape(side, [(near, 91), (far, 91 - drop), (far, 129), (near, 129)])
            for row in 0..<6 {
                let top = 95 + Double(row) * 6
                context.americasShape(
                    near < far ? ink.ridge : ink.deep,
                    [
                        (near + span * 0.05, top), (near + span * 0.95, top - drop * 0.95),
                        (near + span * 0.95, top + 1.8 - drop * 0.95), (near + span * 0.05, top + 1.8),
                    ])
            }
        }

        static let ship: NativeCountryTravel = { context, ink, travel in
            let left = 10 + 44 * travel
            context.americasLine(ink.pale, 0.7, [(left + 72, 107.4), (left + 86, 96)])
            mule(&context, ink, left: left + 84, distance: 44 * travel)
            context.americasBox(ink.pale, left + 5, 92, 11, 16)
            context.americasBox(ink.stone, left + 12, 92, 4, 16)
            context.americasBox(ink.pale, left + 3, 91, 15, 2.2)
            context.americasBox(ink.deep, left + 6, 94, 9, 1.8)
            context.americasBox(ink.roof, left + 1.4, 95, 3.4, 13)
            context.americasBox(ink.deep, left + 1.4, 95, 3.4, 2.4)
            let paints = [ink.accent, ink.leaf, ink.roof, ink.slope, ink.pale]
            for column in 0..<6 {
                for row in 0..<(column == 5 ? 2 : 3) {
                    context.americasBox(
                        paints[(column * 2 + row * 3) % 5], left + 18 + Double(column) * 7.9,
                        103.6 - Double(row) * 4.4, 7.3, 3.8)
                }
            }
            context.americasBox(ink.ridge, left + 69.4, 95, 1.2, 12)
            context.americasShape(
                ink.deep,
                [
                    (left, 107), (left + 64, 107.6), (left + 68, 105.4), (left + 77, 105.4), (left + 72, 118.4),
                    (left + 3, 118.4),
                ])
            context.americasBox(ink.pale, left + 1.4, 109.4, 66, 0.9)
            context.americasShape(
                ink.roof, [(left + 2.4, 116), (left + 73, 116), (left + 71.6, 121), (left + 4.6, 121)])
            context.americasWake(ink, stern: CGPoint(x: left + 3, y: 121), bow: left + 73, travel: travel)
        }

        private static func mule(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, left: Double, distance: Double
        ) {
            context.americasBox(ink.stone, left, 93.4, 17, 4)
            context.americasBox(ink.pale, left + 5.6, 89, 6, 5)
            context.americasBox(ink.deep, left + 6.6, 90, 4, 2)
            context.americasBox(ink.accent, left, 95.6, 17, 1.2)
            for center in [left + 3.2, left + 13.8] {
                context.disc(CGPoint(x: center, y: 98), 1.7, ink.deep)
                context.americasPlaced(
                    CGPoint(x: center, y: 98), turn: NativeAmericasGait.turn(distance, radius: 1.7)
                ).americasBox(ink.stone, -1.2, -0.4, 2.4, 0.8)
            }
        }
    }
#endif
