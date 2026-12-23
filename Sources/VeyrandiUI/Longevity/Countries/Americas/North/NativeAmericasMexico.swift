#if os(iOS)
    import SwiftUI

    enum NativeMexicoScene {
        static let hill: NativeCountryDrawing = { context, ink in
            context.americasLand(
                ink.slope,
                [(20, 132), (36, 116), (58, 97), (84, 76), (104, 60), (122, 52), (142, 56), (170, 70), (224, 64)])
            context.americasLand(ink.stone, [(118, 122), (110, 76), (122, 53), (142, 56), (170, 70), (224, 64)])
            smallBalloon(&context, ink, CGPoint(x: 199, y: 26))
        }

        private static func smallBalloon(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ place: CGPoint
        ) {
            context.americasBlob(
                ink.leaf,
                [
                    (place.x - 9, place.y - 4), (place.x - 6, place.y - 12), (place.x + 6, place.y - 12),
                    (place.x + 9, place.y - 4), (place.x + 3, place.y + 10), (place.x - 3, place.y + 10),
                ])
            context.americasBlob(
                ink.pale,
                [
                    (place.x - 3, place.y - 4), (place.x - 2, place.y - 11), (place.x + 2, place.y - 11),
                    (place.x + 3, place.y - 4), (place.x + 1, place.y + 8), (place.x - 1, place.y + 8),
                ])
            for side in [-1.4, 1.4] {
                context.americasLine(ink.ridge, 0.7, [(place.x + side, place.y + 8), (place.x + side, place.y + 12)])
            }
            context.americasBox(ink.ridge, place.x - 2.2, place.y + 11.4, 4.4, 3.2)
        }

        static let pyramid: NativeCountryDrawing = { context, ink in
            let bodies: [(Double, Double, CGSize)] = [
                (117, 98, CGSize(width: 98, height: 76)), (98, 81, CGSize(width: 73, height: 53)),
                (81, 68, CGSize(width: 50, height: 35)), (68, 62, CGSize(width: 32, height: 28)),
                (62, 50, CGSize(width: 25, height: 14)),
            ]
            for (base, top, half) in bodies {
                body(&context, ink, base: base, top: top, half: half)
            }
            context.americasShape(ink.stone, [(134, 50), (138, 47.6), (158, 47.6), (162, 50)])
            for (base, top, half) in bodies {
                let wide = 5 + (base - 50) * 0.09, narrow = 5 + (top - 50) * 0.09
                context.americasShape(
                    ink.pale,
                    [(148 - wide - 2, base), (148 - narrow - 2, top), (148 + narrow + 2, top), (148 + wide + 2, base)])
                context.americasShape(
                    ink.slope, [(148 - wide, base), (148 - narrow, top), (148 + narrow, top), (148 + wide, base)])
                for step in stride(from: top + 1.4, to: base - 0.6, by: half.width > 40 ? 2.6 : 2.2) {
                    context.americasBox(ink.pale, 148 - narrow, step, narrow * 2, 0.8)
                }
            }
            for (left, top, width) in [
                (92.0, 107.0, 7.0), (110.0, 111.0, 8.0), (100.0, 102.0, 5.0), (122.0, 104.0, 6.0), (104.0, 91.0, 7.0),
                (118.0, 86.0, 6.0), (124.0, 94.0, 5.0), (120.0, 75.0, 6.0), (130.0, 72.0, 4.0), (134.0, 57.0, 4.0),
            ] {
                context.americasBox(ink.slope, left, top, width, 1)
            }
        }

        private static func body(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, base: Double, top: Double, half: CGSize
        ) {
            let warm = ink.stone.mix(with: ink.accent, by: 0.16), dim = ink.slope.mix(with: ink.accent, by: 0.14)
            context.americasShape(
                warm,
                [
                    (148 - half.width, base), (148 - half.height, top), (148 + half.height, top),
                    (148 + half.width, base),
                ])
            context.americasShape(
                dim,
                [
                    (148 + half.width * 0.36, base), (148 + half.height * 0.42, top), (148 + half.height, top),
                    (148 + half.width, base),
                ])
            context.americasBox(ink.pale, 148 - half.height, top, half.height * 1.42, 1.2)
            context.americasBox(ink.stone, 148 + half.height * 0.42, top, half.height * 0.58, 1.2)
        }

        static let avenue: NativeCountryDrawing = { context, ink in
            context.americasLand(ink.americasSand, [(18, 132), (46, 122), (100, 117), (222, 116)])
            platform(&context, ink, left: 66, width: 44)
            platform(&context, ink, left: 176, width: 46)
            context.americasLand(ink.leaf, [(24, 132), (56, 126), (110, 127), (222, 125.6)])
            nopal(&context, ink)
            agave(&context, ink, center: 78, base: 129)
            agave(&context, ink, center: 170, base: 129)
            context.ground(ink)
        }

        private static func platform(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, left: Double, width: Double
        ) {
            let right = left + width, middle = left + width / 2
            context.americasShape(ink.slope, [(left, 124), (left + 5, 116), (right - 5, 116), (right, 124)])
            context.americasBox(ink.pale, left + 3, 105, width - 6, 11)
            context.americasBox(ink.roof, left + 5, 107, width - 10, 7)
            context.americasBox(ink.stone, left + 2, 115, width - 4, 1.4)
            context.americasShape(
                ink.pale, [(middle - 9, 124), (middle - 6, 105), (middle + 6, 105), (middle + 9, 124)])
            context.americasShape(
                ink.slope, [(middle - 6, 124), (middle - 4, 105), (middle + 4, 105), (middle + 6, 124)])
            for step in 0..<6 { context.americasBox(ink.pale, middle - 5, 107 + Double(step) * 3, 10, 0.9) }
        }

        private static func nopal(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            for (left, top, turn) in [
                (203.0, 118.0, -14.0), (212.0, 117.0, 16.0), (197.0, 106.0, -28.0), (206.0, 105.0, 4.0),
                (216.0, 104.0, 24.0), (202.0, 94.0, -10.0),
            ] {
                let pad = context.americasPlaced(CGPoint(x: left, y: top), turn: turn)
                pad.americasOval(ink.americasLeafShade, -4.8, -7.4, 10, 15)
                pad.americasOval(ink.leaf, -5, -7.4, 7.8, 14)
                for spot in [(-2.4, -3.6), (0.4, 0), (-2.6, 3)] {
                    pad.americasBox(ink.americasLeafLight, spot.0, spot.1, 1, 1)
                }
                if top < 107 {
                    pad.americasOval(ink.roof, -3.4, -10, 2.8, 4)
                    pad.americasOval(ink.roof, 0.6, -9.6, 2.8, 4)
                }
            }
        }

        private static func agave(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, center: Double, base: Double
        ) {
            for (lean, rise) in [
                (-12.0, 5.0), (12.0, 5.0), (-9.6, 10.0), (9.6, 10.0), (-5.0, 14.0), (5.2, 14.0), (0.0, 15.6),
            ] {
                context.americasShape(
                    abs(lean) > 10 || lean == 0 ? ink.americasLeafShade : ink.americasLeafLight,
                    [
                        (center - 2.6 + lean * 0.12, base), (center + lean, base - rise),
                        (center + 2.6 + lean * 0.12, base),
                    ])
            }
        }

        static let balloon: NativeCountryTravel = { context, ink, travel in
            let place = CGPoint(x: 52 + 40 * travel, y: 66 - 28 * travel)
            let local = context.americasPlaced(place, turn: sin(travel * 7) * 3)
            let half = 20.0
            func gore(_ near: Double, _ far: Double) -> Path {
                Path { path in
                    path.move(to: CGPoint(x: near * 3, y: 25))
                    path.addCurve(
                        to: CGPoint(x: 0, y: -22), control1: CGPoint(x: near * half * 1.24, y: 4),
                        control2: CGPoint(x: near * half * 1.16, y: -22))
                    path.addCurve(
                        to: CGPoint(x: far * 3, y: 25), control1: CGPoint(x: far * half * 1.16, y: -22),
                        control2: CGPoint(x: far * half * 1.24, y: 4))
                    path.closeSubpath()
                }
            }
            let paints = [ink.roof, ink.accent, ink.pale, ink.leaf, ink.pale, ink.accent, ink.americasSandShade]
            let edges = [-1.0, -0.76, -0.46, -0.16, 0.16, 0.46, 0.76, 1.0]
            for index in 0..<7 { local.fill(gore(edges[index], edges[index + 1]), with: .color(paints[index])) }
            local.americasShape(ink.ridge, [(-3.4, 24.4), (3.4, 24.4), (2.6, 27), (-2.6, 27)])
            let flame = 3.4 + sin(travel * 40) * 1.2
            local.americasShape(ink.accent, [(-1.2, 31), (0, 31 - flame), (1.2, 31)])
            for side in [-1.0, 1] { local.americasLine(ink.ridge, 0.7, [(side * 2.6, 26.6), (side * 3.4, 33)]) }
            local.americasBox(ink.americasWood, -4, 33, 8, 6)
            local.americasBox(ink.deep, -4.4, 32.4, 8.8, 1.4)
            for left in [-1.6, 1] { local.americasBox(ink.deep, left, 34.6, 0.8, 4) }
        }
    }
#endif
