#if os(iOS)
    import SwiftUI

    enum NativeNorwayScene {
        static let fjord: NativeCountryDrawing = { context, ink in
            context.westernEuropeShapes([
                (
                    ink.slope,
                    [
                        (52, 110), (62, 92), (70, 72), (78, 60), (84, 48), (92, 56), (100, 70), (106, 86), (114, 96),
                        (130, 74), (142, 60), (150, 50), (166, 40), (176, 30), (190, 24), (204, 32), (220, 26),
                        (220, 112),
                        (52, 112),
                    ]
                ),
                (
                    ink.mid,
                    [(84, 48), (92, 56), (100, 70), (106, 86), (112, 112), (90, 112), (94, 90), (86, 74), (90, 62)]
                ),
                (ink.pale, [(78, 60), (84, 48), (88, 56), (84, 64), (81, 60), (77, 68), (75, 65)]),
                (ink.mid, [(190, 24), (204, 32), (220, 26), (220, 112), (186, 112), (192, 80), (184, 56)]),
                (ink.pale, [(176, 30), (190, 24), (192, 34), (185, 40), (181, 36), (174, 44), (170, 37)]),
                (ink.pale, [(210, 30), (220, 26), (220, 38), (214, 42)]),
                (
                    ink.leaf,
                    [
                        (52, 112), (60, 98), (70, 92), (80, 98), (92, 90), (104, 98), (116, 92), (126, 82), (140, 74),
                        (150, 80), (168, 66), (184, 72), (200, 58), (212, 64), (220, 58), (220, 112),
                    ]
                ),
                (ink.westernEuropeForest, [(92, 90), (104, 98), (116, 92), (112, 112), (86, 112)]),
                (
                    ink.westernEuropeForest,
                    [(184, 72), (200, 58), (212, 64), (220, 58), (220, 112), (178, 112), (192, 90)]
                ),
            ])
            context.westernEuropeShapes([
                (
                    ink.pale,
                    [(75, 82), (77.4, 81), (76.6, 91), (78.6, 101), (79, 110), (75.4, 110), (74.4, 98), (73.6, 90)]
                )
            ])
            context.water(top: 109, from: 16, ink)
        }

        static let church: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(
                ink.leaf,
                [
                    (100, 132), (106, 122), (114, 116.4), (130, 114), (180, 113), (220, 111), (220, 132),
                ])
            chancel(context, ink)
            galleries(context, ink)
            nave(context, ink)
            portals(context, ink)
            turret(context, ink)
        }

        static func roof(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect, inset: Double, rows: Int
        ) {
            let split = 0.64, left = frame.minX, right = frame.maxX, base = frame.maxY, top = frame.minY
            context.westernEuropeShapes([
                (ink.westernEuropeTar, [(left, base), (left + inset, top), (right - inset, top), (right, base)]),
                (
                    ink.westernEuropeTar.mix(with: ink.deep, by: 0.55),
                    [
                        (left + frame.width * split, base), (left + frame.width * split, top), (right - inset, top),
                        (right, base),
                    ]
                ),
            ])
            for row in 1...rows {
                let part = Double(row) / Double(rows + 1), edge = inset * (1 - part) + 1.4
                context.westernEuropeBars(
                    ink.westernEuropeBrown,
                    [[left + edge, top + frame.height * part, frame.width - edge * 2, 0.9]])
            }
            context.westernEuropeBars(ink.westernEuropeBrown, [[left, base - 0.9, frame.width, 1.4]])
        }

        static func dragon(_ context: GraphicsContext, _ ink: NativeCountryInk, at place: CGPoint, side: Double) {
            context.westernEuropeCurve(
                ink.westernEuropeTar,
                [
                    (place.x - side * 2, place.y + 1.4), (place.x + side * 2.4, place.y - 1.4),
                    (place.x + side * 4.6, place.y - 6), (place.x + side * 8, place.y - 7),
                    (place.x + side * 7, place.y - 4.4), (place.x + side * 6, place.y),
                    (place.x + side * 2, place.y + 3),
                ])
        }

        static func galleries(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let wood = ink.westernEuropeBrown
            context.westernEuropeBars(ink.stone, [[117, 114.6, 84, 2.6]])
            context.westernEuropeBars(wood, [[119, 104, 80, 11]])
            context.westernEuropeArcade(ink.deep, CGRect(x: 121, y: 106.4, width: 24, height: 5), count: 6, share: 0.6)
            context.westernEuropeArcade(ink.deep, CGRect(x: 172, y: 106.4, width: 26, height: 5), count: 6, share: 0.6)
            roof(context, ink, CGRect(x: 114, y: 95, width: 90, height: 10.4), inset: 8, rows: 2)
            context.westernEuropeBars(wood, [[125, 89, 66, 6]])
            roof(context, ink, CGRect(x: 121, y: 77, width: 73, height: 13), inset: 10, rows: 3)
        }
    }
#endif
