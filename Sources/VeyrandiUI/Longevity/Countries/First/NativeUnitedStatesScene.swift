#if os(iOS)
    import SwiftUI

    enum NativeUnitedStatesScene {
        static let headlands: NativeCountryDrawing = { context, ink in
            let pen = NativeLandmarkPen(context: context)
            context.sun(CGPoint(x: 112, y: 42), radius: 16, ink)
            pen.curve(
                ink.stone,
                [
                    (86, 124), (98, 101), (112, 92), (128, 95), (146, 88), (170, 95), (196, 90), (232, 98),
                    (232, 124),
                ])
            pen.curve(
                ink.slope,
                [(38, 114), (44, 107), (53, 100), (64, 96), (78, 99), (92, 105), (108, 110), (116, 114)])
            pen.shape(ink.mid, [(64, 97), (72, 101), (70, 107), (82, 112), (94, 113), (60, 113), (57, 106)])
            pen.shape(ink.mid, [(44, 107), (50, 109), (48, 113), (39, 113)])
            context.water(top: 113, from: 24, ink)
        }

        private static func road(_ part: Double) -> (Double, Double, Double) {
            if part < 0 { return (164 - 97 * part, 84 + 15 * part, 1 - 0.5 * part) }
            let depth = 2.2 * part / (1 + 1.2 * part)
            return (164 - 88 * depth, 84 + 11 * depth, 1 - 0.54 * depth)
        }

        private static func cable(_ part: Double) -> (Double, Double) {
            let (across, down, scale) = road(part)
            let sag =
                part < 0
                ? pow(max(1 + part / 0.78, 0), 1.6)
                : part > 1 ? pow(max(1 - (part - 1) / 0.6, 0), 1.5) : 0.96 * pow(2 * part - 1, 2) + 0.04
            let anchor =
                part < 0 ? 9 : part > 1 ? -4 * max(1 - (part - 1) / 0.6, 0) : 4 - 13 * (scale - 0.46) / 0.54
            return (across + anchor, down - 72 * scale * sag)
        }

        static let bridge: NativeCountryDrawing = { context, ink in
            let pen = NativeLandmarkPen(context: context)
            let shade = ink.roof.mix(with: ink.deep, by: 0.34)
            tower(pen.moved(76, 95, scale: 0.46), ink, shade)
            deck(pen, ink, shade, from: 0, to: 1.6)
            tower(pen.moved(164, 84), ink, shade)
            deck(pen, ink, shade, from: -0.66, to: 0.13)
            for index in 1..<20 {
                let part = Double(index) / 20, top = cable(part)
                pen.box(ink.roof, top.0 - 0.35, top.1, 0.7, road(part).1 - top.1)
            }
            for index in 1..<7 {
                let part = -Double(index) / 10, top = cable(part)
                pen.box(ink.roof, top.0 - 0.4, top.1, 0.8, road(part).1 - top.1)
            }
            pen.line(ink.roof, 1.5, (0...30).map { cable(Double($0) / 30) })
            pen.line(ink.roof, 1.7, (0...8).map { cable(-0.001 - Double($0) / 12) })
            pen.line(ink.roof, 1, (0...8).map { cable(1.001 + Double($0) * 0.6 / 8) })
        }

        private static func deck(
            _ pen: NativeLandmarkPen, _ ink: NativeCountryInk, _ shade: Color, from start: Double, to end: Double
        ) {
            let steps = 28, spots = (0...steps).map { road(start + (end - start) * Double($0) / Double(steps)) }
            func band(_ color: Color, _ top: Double, _ bottom: Double) {
                pen.shape(
                    color,
                    spots.map { ($0.0, $0.1 + top * $0.2) } + spots.reversed().map { ($0.0, $0.1 + bottom * $0.2) })
            }
            band(shade.mix(with: ink.deep, by: 0.45), 0, 8)
            pen.line(
                ink.roof, 0.8, spots.enumerated().map { ($1.0, $1.1 + ($0.isMultiple(of: 2) ? 2.6 : 7) * $1.2) })
            band(ink.roof, 7, 8.6)
            band(ink.roof, 0, 2.6)
        }

        private static func tower(_ pen: NativeLandmarkPen, _ ink: NativeCountryInk, _ shade: Color) {
            pen.box(ink.pale, -19, 33, 38, 7)
            pen.box(ink.stone, 6, 33, 13, 7)
            for (top, foot) in [(10.0, 20.0), (22.0, 32.0)] {
                pen.line(shade, 1.9, [(-7, top), (7, foot)])
                pen.line(shade, 1.9, [(7, top), (-7, foot)])
            }
            pen.box(shade, -8, 19.6, 16, 2.6)
            for side in [-1.0, 1.0] {
                let left = side < 0 ? -15.0 : 6.4
                pen.box(ink.roof, left, 0, 8.6, 34)
                pen.box(shade, left + 5.4, 0, 3.2, 34)
            }
            for (index, floor) in [(0.0, 21.0), (21.0, 19.0), (40.0, 17.0), (57.0, 15.0)].enumerated() {
                let outer = 14 - Double(index) * 0.9, leg = 7.8 - Double(index) * 0.8, top = -floor.0 - floor.1
                for left in [-outer, outer - leg] {
                    pen.box(ink.roof, left, top, leg, floor.1 + 0.4)
                    pen.box(shade, left + leg * 0.62, top, leg * 0.38, floor.1 + 0.4)
                }
                let inner = outer - leg
                pen.box(ink.roof, -inner, top, inner * 2, 4.4)
                pen.boxes(shade, [[-inner, top + 3.4, inner * 2, 1], [-inner * 0.5, top + 1, inner, 1.2]])
                pen.shape(ink.roof, [(-inner, top + 4.2), (-inner + 2.4, top + 4.2), (-inner, top + 7)])
                pen.shape(ink.roof, [(inner, top + 4.2), (inner - 2.4, top + 4.2), (inner, top + 7)])
            }
            pen.boxes(ink.roof, [[-11.6, -73.6, 6, 2], [5.6, -73.6, 6, 2]])
        }

        static let shore: NativeCountryDrawing = { context, ink in
            let pen = NativeLandmarkPen(context: context)
            pen.shape(
                ink.ridge,
                [(150, 132), (164, 126), (176, 125), (184, 119), (196, 117), (206, 110), (220, 108), (220, 132)])
            pen.shape(ink.mid, [(184, 119), (196, 117), (206, 110), (212, 109), (204, 118), (190, 124), (178, 126)])
            pen.shape(ink.slope, [(156, 130), (164, 126), (172, 125.4), (168, 129.6)])
            for (center, base, height) in [(197.0, 119.0, 17.0), (208.0, 113.0, 24.0), (217.0, 111.0, 20.0)] {
                pen.line(ink.deep, 1.5, [(center - 1, base + 2), (center, base - height * 0.5)])
                for (left, rise, width) in [(-0.62, 0.62, 0.9), (-0.3, 0.86, 0.86), (-0.2, 1.06, 0.62)] {
                    pen.oval(
                        rise < 0.8 ? ink.leaf.mix(with: ink.deep, by: 0.34) : ink.leaf, center + left * height,
                        base - rise * height, width * height, height * 0.26)
                }
            }
            context.ground(ink)
        }

        static func sloop(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeLandmarkPen(context: context)
            let bank = 38 + 30 * travel, veil = 116 + 18 * travel
            let bands = [
                [bank + 8, 98.6, 24], [bank, 102, 46], [bank + 14, 105.4, 40], [veil, 103.6, 26], [veil - 6, 107, 30],
            ]
            for band in bands {
                let frame = CGRect(x: band[0], y: band[1], width: band[2], height: 4)
                context.fill(Capsule().path(in: frame), with: .color(ink.pale))
            }
            let boat = pen.moved(42 + 62 * travel, 124 + 0.5 * sin(travel * 16), turn: 5 + 2.4 * sin(travel * 11))
            boat.shape(ink.deep, [(-0.5, -24), (0.5, -24), (0.6, -2), (-0.6, -2)])
            boat.curve(ink.accent, [(-1.2, -23), (-1, -12), (-1.2, -4), (-6, -3.6), (-10, -4.2), (-7, -12)])
            boat.line(ink.roof, 0.8, [(-6.4, -12.4), (-1.4, -12)])
            boat.line(ink.roof, 0.8, [(-8.6, -8), (-1.4, -7.6)])
            boat.curve(ink.stone, [(1.2, -21), (6, -11), (9.6, -3.6), (5, -4.2), (1.4, -4), (1.8, -12)])
            boat.shape(ink.pale, [(-11, -2.4), (11.6, -2.8), (8, 2.4), (-8.6, 2.4)])
            boat.shape(ink.roof, [(-10, -0.8), (10.2, -1), (9.4, 0.4), (-9.4, 0.4)])
            boat.box(ink.deep, -4, -3.8, 6, 1.6)
            let wake = 42 + 62 * travel
            pen.boxes(
                ink.pale,
                [
                    [wake - 13 - 11 * travel, 125.6, 3 + 9 * travel, 0.9],
                    [wake - 12 - 6 * travel, 123.2, 2 + 5 * travel, 0.8], [wake + 11, 125.8, 6, 0.8],
                ])
        }
    }
#endif
