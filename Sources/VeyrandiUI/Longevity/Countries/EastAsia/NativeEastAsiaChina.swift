#if os(iOS)
    import SwiftUI

    enum NativeChinaScene {
        static let ranges: NativeCountryDrawing = { context, ink in
            let crest = [
                (66.0, 132.0), (88, 106), (104, 88), (118, 78), (130, 64), (142, 56), (154, 62), (168, 50), (182, 42),
                (196, 52), (208, 48), (220, 54),
            ]
            context.eastAsiaFill(ink.slope, .polygon(crest + [(220, 132)]))
            context.eastAsiaFill(
                ink.mid.mix(with: ink.pale, by: 0.22),
                .polygon([(142, 56), (154, 62), (162, 80), (158, 132), (134, 132), (150, 88)]),
                .polygon([(182, 42), (196, 52), (202, 72), (204, 132), (176, 132), (190, 78)]),
                .polygon([(118, 78), (130, 64), (128, 90), (136, 132), (110, 132), (122, 100)]))
            wall(&context, ink, Array(crest.dropFirst(2)), height: 2.8...4.6)
            tower(&context, ink, CGPoint(x: 142, y: 56), size: 10)
            tower(&context, ink, CGPoint(x: 182, y: 42), size: 12)
        }

        static let ridge: NativeCountryDrawing = { context, ink in
            let crest = [
                (18.0, 132.0), (40, 121), (60, 110), (80, 104), (100, 109), (120, 100), (140, 88), (156, 82),
                (180, 82), (196, 90), (208, 88), (220, 82),
            ]
            context.eastAsiaFill(ink.ridge, .polygon(crest + [(220, 132)]))
            wall(&context, ink, crest, height: 1.6...11)
            tower(&context, ink, CGPoint(x: 80, y: 105), size: 15)
            tower(&context, ink, CGPoint(x: 168, y: 84), size: 27)
        }

        static let pines: NativeCountryDrawing = { context, ink in
            let shade = ink.leaf.mix(with: ink.deep, by: 0.35)
            context.eastAsiaFill(
                shade, .eastAsiaLand([(56, 132), (90, 122), (128, 118), (160, 108), (196, 112), (220, 104)]))
            context.eastAsiaFill(
                ink.leaf, .eastAsiaLand([(104, 132), (140, 126), (170, 122), (200, 124), (220, 118)]))
            for (center, base, height) in [(196.0, 122.0, 26.0), (210.0, 122.0, 20.0), (120.0, 128.0, 17.0)] {
                context.eastAsiaPine(center, base: base, height: height, ink)
            }
            context.ground(ink)
        }

        static func kite(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let head = CGPoint(x: 104 + 62 * travel, y: 36 - 17 * travel)
            for index in (1..<10).reversed() {
                let back = Double(index) * 5.4
                let place = CGPoint(
                    x: head.x - back, y: head.y + back * 0.22 + 2.8 * sin(back * 0.17 - travel * 9))
                context.disc(place, 4 - Double(index) * 0.17, index.isMultiple(of: 2) ? ink.accent : ink.roof)
                context.disc(place, 1.3, ink.pale)
            }
            context.eastAsiaLine(ink.roof, [(head.x - 1, head.y - 3), (head.x - 5, head.y - 8)], width: 1.3)
            context.eastAsiaLine(ink.roof, [(head.x + 1, head.y - 3), (head.x - 1, head.y - 8.6)], width: 1.3)
            context.eastAsiaFill(
                ink.accent, .eastAsiaOval(head.x, head.y, 10, 9),
                .polygon([
                    (head.x + 2, head.y - 3), (head.x + 9, head.y - 1.6), (head.x + 9, head.y + 0.6),
                    (head.x + 3, head.y + 1),
                ]),
                .polygon([(head.x + 1, head.y + 1.6), (head.x + 8, head.y + 3), (head.x + 1, head.y + 4.4)]))
            context.disc(CGPoint(x: head.x + 1.4, y: head.y - 1.4), 1.6, ink.pale)
            context.disc(CGPoint(x: head.x + 1.7, y: head.y - 1.4), 0.8, ink.deep)
        }

        private static func wall(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ crest: [(Double, Double)],
            height: ClosedRange<Double>
        ) {
            let origin = crest[0].0, span = crest[crest.count - 1].0 - origin
            for (start, end) in zip(crest, crest.dropFirst()) {
                let grow = (height.upperBound - height.lowerBound) / span
                let near = height.lowerBound + grow * (start.0 - origin)
                let far = height.lowerBound + grow * (end.0 - origin)
                context.eastAsiaFill(
                    ink.pale,
                    .polygon([
                        (start.0, start.1 - near), (end.0, end.1 - far), (end.0, end.1 + 1), (start.0, start.1 + 1),
                    ]))
                context.eastAsiaFill(
                    ink.stone,
                    .polygon([
                        (start.0, start.1 - near * 0.42), (end.0, end.1 - far * 0.42), (end.0, end.1 + 1),
                        (start.0, start.1 + 1),
                    ]))
                let step = near * 0.6
                for place in stride(from: start.0, to: end.0 - step * 0.4, by: step) {
                    let share = (place - start.0) / (end.0 - start.0)
                    let top = start.1 + (end.1 - start.1) * share - near - (far - near) * share
                    context.eastAsiaFill(ink.pale, .box(place, top - near * 0.24, step * 0.55, near * 0.4))
                }
            }
        }

        private static func tower(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, size: Double
        ) {
            let half = size / 2, top = foot.y - size
            context.eastAsiaFill(
                ink.pale,
                .polygon([
                    (foot.x - half, top), (foot.x + half, top), (foot.x + half * 1.1, foot.y + 4),
                    (foot.x - half * 1.1, foot.y + 4),
                ]))
            context.eastAsiaFill(
                ink.stone,
                .polygon([
                    (foot.x + half * 0.34, top), (foot.x + half, top), (foot.x + half * 1.1, foot.y + 4),
                    (foot.x + half * 0.34, foot.y + 4),
                ]))
            for index in 0..<5 {
                context.eastAsiaFill(
                    index < 3 ? ink.pale : ink.stone,
                    .box(foot.x - half + Double(index) * size * 0.215, top - size * 0.1, size * 0.14, size * 0.12))
            }
            context.eastAsiaFill(ink.mid, .box(foot.x - half, top + size * 0.14, size, max(size * 0.05, 0.7)))
            for index in 0..<3 {
                context.eastAsiaFill(
                    ink.deep,
                    .eastAsiaArch(
                        foot.x - half * 0.72 + Double(index) * size * 0.28, top + size * 0.34, size * 0.16, size * 0.28)
                )
            }
        }
    }

    enum NativeHongKongScene {
        static let peak: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.slope,
                .eastAsiaLand([
                    (54, 132), (80, 116), (104, 80), (130, 42), (152, 10), (176, 8), (196, 26), (210, 18), (220, 20),
                ]))
            context.eastAsiaFill(
                ink.mid.mix(with: ink.pale, by: 0.22),
                .eastAsiaLand([(150, 132), (166, 84), (168, 44), (184, 18), (206, 34), (220, 28)]))
            for (left, top, width) in [
                (82.0, 82.0, 11.0), (95.0, 66.0, 11.0), (120.0, 56.0, 12.0), (146.0, 62.0, 11.0), (170.0, 50.0, 12.0),
                (196.0, 58.0, 11.0),
            ] {
                context.eastAsiaFill(ink.mid, .box(left, top, width, 132 - top))
                context.eastAsiaFill(ink.ridge, .box(left + width * 0.68, top, width * 0.32, 132 - top))
                context.eastAsiaFill(ink.mid, .box(left + 3, top - 3, width - 6, 3))
                context.windows(
                    CGRect(x: left + 0.6, y: top + 2, width: width * 0.64, height: 44), columns: 2, rows: 9, ink.pale)
            }
            for (left, top, width) in [
                (107.0, 74.0, 12.0), (133.0, 46.0, 12.0), (158.0, 68.0, 11.0), (183.0, 42.0, 12.0), (208.0, 48.0, 12.0),
            ] {
                context.wall(CGRect(x: left, y: top, width: width, height: 132 - top), ink)
                context.eastAsiaFill(ink.stone, .box(left + 3, top - 3, width - 6, 3))
                context.windows(
                    CGRect(x: left + 1, y: top + 2, width: width - 2, height: 48), columns: 3, rows: 10, ink.mid)
            }
        }

        static let houses: NativeCountryDrawing = { context, ink in
            let tints = [ink.leaf, ink.roof, ink.accent, ink.mid]
            for (index, unit) in [(100.0, 92.0, 28.0), (128.0, 84.0, 30.0), (158.0, 90.0, 28.0), (186.0, 80.0, 34.0)]
                .enumerated()
            {
                shophouse(
                    &context, ink, CGRect(x: unit.0, y: unit.1, width: unit.2, height: 132 - unit.1),
                    ink.pale.mix(with: tints[index], by: 0.3))
            }
            for (left, top, height) in [(124.0, 88.0, 16.0), (154.0, 92.0, 13.0), (182.0, 86.0, 17.0)] {
                context.eastAsiaFill(ink.deep, .box(left - 1, top + 2, 9, 0.9))
                context.eastAsiaFill(ink.roof, .box(left, top, 6, height))
                context.eastAsiaFill(ink.accent, .box(left + 1.2, top + 1.4, 3.6, height - 2.8))
            }
        }

        static let street: NativeCountryDrawing = { context, ink in
            context.tree(86, base: 130, height: 26, ink)
            context.tree(74, base: 130, height: 19, ink)
            context.eastAsiaFill(ink.ridge, .box(56, 94, 1.4, 36))
            context.eastAsiaLine(ink.ridge, [(48, 97), (220, 97)], width: 0.8)
            context.ground(ink)
        }

        static func tram(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 46 + 104 * travel
            context.eastAsiaLine(ink.deep, [(left + 13, 102), (left + 8, 97.4)], width: 0.9)
            context.eastAsiaFill(
                ink.accent,
                .polygon([
                    (left, 103), (left + 2, 101), (left + 27, 101), (left + 29, 103), (left + 29, 127), (left, 127),
                ]))
            context.eastAsiaFill(ink.pale, .box(left, 112, 29, 1.8), .box(left + 2, 100.4, 25, 1.4))
            for top in [104.0, 115.0] {
                context.windows(
                    CGRect(x: left + 0.8, y: top - 1.4, width: 27.4, height: 9), columns: 4, rows: 1, ink.deep)
            }
            context.eastAsiaFill(ink.roof, .box(left, 122.6, 29, 3))
            for wheel in [8.0, 21.0] { context.disc(CGPoint(x: left + wheel, y: 127), 2.1, ink.deep) }
        }

        private static func shophouse(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect, _ color: Color
        ) {
            let left = frame.minX, top = frame.minY, width = frame.width
            context.fill(Path(frame), with: .color(color))
            context.eastAsiaFill(
                color,
                .polygon([
                    (left + width * 0.2, top), (left + width * 0.3, top - 4), (left + width * 0.7, top - 4),
                    (left + width * 0.8, top),
                ]))
            context.eastAsiaFill(ink.ridge, .box(left - 0.6, top, width + 1.2, 1.2))
            for floor in 0..<2 {
                let base = top + 3.4 + Double(floor) * 12
                for bay in 0..<3 {
                    let place = left + 2.4 + Double(bay) * (width - 3.4) / 3
                    context.eastAsiaFill(ink.deep, .box(place, base, (width - 9) / 3, 6))
                    context.eastAsiaFill(ink.mid, .box(place, base + 6, (width - 9) / 3, 3))
                }
            }
            context.eastAsiaFill(ink.deep, .box(left + 2, 117, width - 4, 15))
            context.eastAsiaFill(
                ink.roof, .polygon([(left + 1, 114), (left + width - 1, 114), (left + width, 118), (left, 118)]))
            context.eastAsiaFill(color, .box(left + width / 2 - 1, 118, 2, 14))
        }
    }
#endif
