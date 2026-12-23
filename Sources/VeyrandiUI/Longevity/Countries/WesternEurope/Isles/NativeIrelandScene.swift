#if os(iOS)
    import SwiftUI

    enum NativeIrelandScene {
        static let cliffs: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 84, y: 40), radius: 10, ink)
            headland(
                context, ink, top: [(84, 97), (94, 90), (112, 86), (130, 84)], foot: 118,
                paint: (ink.slope, ink.westernEuropeMeadow))
            headland(
                context, ink, top: [(104, 86), (112, 78), (130, 74), (152, 72)], foot: 120,
                paint: (ink.mid, ink.leaf))
            context.water(top: 117, from: 14, ink)
        }

        static func headland(
            _ context: GraphicsContext, _ ink: NativeCountryInk, top: [(Double, Double)], foot: Double,
            paint: (face: Color, grass: Color)
        ) {
            let start = top[0], end = top[top.count - 1]
            context.westernEuropeShape(
                paint.face,
                top + [(end.0, foot), (start.0 - 4, foot), (start.0 - 2, foot - 12), (start.0 + 1, start.1 + 8)])
            for layer in 1..<4 {
                let drop = Double(layer) * 8
                context.westernEuropeLine(ink.ridge, 0.9, top.map { ($0.0 + 1, $0.1 + drop) })
            }
            context.westernEuropeShape(
                paint.grass,
                top
                    + top.reversed().enumerated().map {
                        ($0.element.0 + 0.6, $0.element.1 + ($0.offset % 2 == 0 ? 3.4 : 2.2))
                    })
        }

        static let tower: NativeCountryDrawing = { context, ink in
            castle(context, ink)
            wing(context, ink)
            let face: [(Double, Double)] = [
                (128, 78), (138, 71), (156, 67), (180, 65), (220, 63), (220, 124), (120, 124), (122, 112), (126, 104),
                (125, 92),
            ]
            context.westernEuropeShape(ink.ridge, face)
            context.westernEuropeShapes([
                (
                    ink.deep,
                    [(152, 70), (160, 72), (158, 88), (164, 104), (160, 124), (148, 124), (152, 106), (148, 90)]
                ),
                (
                    ink.deep,
                    [(192, 68), (202, 68), (198, 90), (206, 108), (204, 124), (190, 124), (194, 104), (188, 86)]
                ),
                (
                    ink.mid,
                    [
                        (127, 80), (138, 74), (150, 72), (146, 90), (150, 106), (146, 124), (120, 124), (122, 112),
                        (126, 104), (125, 92),
                    ]
                ),
            ])
            strata(context, ink)
        }

        static func strata(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            for (index, top) in [79.0, 85.0, 91.0, 97.0, 103.0, 109.0, 115.0].enumerated() {
                let jog = index % 2 == 0 ? 0.0 : 3.0
                context.westernEuropeLine(ink.slope, 0.9, [(128, top + 3), (138, top + 1), (147, top)])
                context.westernEuropeLine(ink.mid, 0.9, [(164 + jog, top - 1), (176, top - 2), (189 - jog, top - 2.6)])
                context.westernEuropeLine(ink.mid, 0.9, [(206 + jog, top - 3), (220, top - 4)])
            }
            context.westernEuropeShapes([
                (ink.westernEuropeForest, [(164, 96), (174, 93), (187, 94), (184, 97), (170, 98.6)]),
                (ink.leaf, [(127, 97), (136, 95), (145, 96.6), (138, 99), (127, 100)]),
                (ink.westernEuropeForest, [(205, 105), (214, 102.6), (220, 103), (220, 106.6), (209, 108)]),
                (
                    ink.leaf,
                    [
                        (124, 82), (128, 76.6), (138, 70), (156, 65.4), (180, 63.4), (220, 61), (220, 66), (204, 68.6),
                        (196, 67.4), (184, 70), (168, 69), (156, 73), (146, 72.4), (136, 77), (130, 80),
                    ]
                ),
                (
                    ink.westernEuropeMeadow,
                    [
                        (128, 76.6), (138, 70), (156, 65.4), (180, 63.4), (220, 61), (220, 63), (180, 65.6),
                        (156, 67.6), (139, 72),
                    ]
                ),
            ])
        }
    }
#endif
