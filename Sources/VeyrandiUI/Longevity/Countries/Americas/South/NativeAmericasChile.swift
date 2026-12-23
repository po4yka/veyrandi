#if os(iOS)
    import SwiftUI

    enum NativeChileScene {
        static let andes: NativeCountryDrawing = { context, ink in
            context.americasShape(
                ink.stone,
                [
                    (28, 132), (48, 112), (62, 99), (74, 88), (84, 74), (94, 64), (104, 72), (112, 66), (122, 50),
                    (131, 41),
                    (139, 48), (150, 66), (176, 80), (176, 132),
                ])
            for snow: NativeAmericasPoints in [
                [(74, 88), (84, 74), (94, 64), (95, 76), (90, 84), (86, 80), (80, 90)],
                [(112, 66), (122, 50), (131, 41), (130, 56), (134, 66), (126, 74), (121, 66), (115, 76)],
            ] { context.americasShape(ink.pale, snow) }
            for shade: NativeAmericasPoints in [
                [(94, 64), (104, 72), (108, 86), (98, 92), (95, 76)],
                [(131, 41), (139, 48), (150, 66), (146, 82), (134, 78), (134, 66), (130, 56)],
            ] { context.americasShape(ink.slope, shade) }
            context.americasCloud(ink.haze, 56, base: 58, width: 28)
            context.americasSmooth(
                ink.mid,
                [(78, 132), (92, 118), (112, 98), (128, 76), (144, 54), (160, 42), (184, 36), (222, 26), (222, 132)])
            context.americasSmooth(ink.ridge, [(150, 132), (160, 100), (172, 70), (184, 46), (222, 30), (222, 132)])
        }

        static let houses: NativeCountryDrawing = { context, ink in
            let cream = ink.accent.mix(with: ink.pale, by: 0.5), mint = ink.leaf.mix(with: ink.pale, by: 0.55)
            context.americasFoliage(
                ink.leaf, ink.americasLeafShade, [(178, 34, 14), (198, 24, 14), (218, 20, 16)], floor: 60)
            context.americasCypress(ink, 201, base: 52, height: 38, width: 9)
            let homes: [(CGRect, Color)] = [
                (CGRect(x: 181, y: 40, width: 19, height: 28), cream),
                (CGRect(x: 203, y: 34, width: 22, height: 34), ink.americasSand),
                (CGRect(x: 168, y: 66, width: 19, height: 26), mint),
                (CGRect(x: 189, y: 62, width: 20, height: 32), ink.pale),
                (CGRect(x: 211, y: 66, width: 14, height: 28), ink.roof),
                (CGRect(x: 148, y: 95, width: 20, height: 28), ink.pale),
                (CGRect(x: 170, y: 91, width: 22, height: 32), cream),
                (CGRect(x: 194, y: 95, width: 30, height: 28), ink.americasSand),
            ]
            for (index, home) in homes.enumerated() {
                house(&context, ink, frame: home.0, color: home.1, gabled: index % 3 == 1)
            }
            context.americasFoliage(
                ink.leaf, ink.americasLeafShade, [(146, 112, 10), (156, 114, 11), (192, 113, 11), (206, 114, 12)],
                floor: 123)
        }

        private static func house(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, frame: CGRect, color: Color, gabled: Bool
        ) {
            let left = frame.minX, top = frame.minY, width = frame.width, side = width * 0.3
            context.americasBox(color, left, top, width, frame.height)
            context.americasBox(color.mix(with: ink.ridge, by: 0.36), left + width - side, top, side, frame.height)
            if gabled {
                context.americasShape(
                    color, [(left, top + 0.4), (left + (width - side) / 2, top - 8), (left + width - side, top + 0.4)])
                context.americasShape(
                    ink.ridge,
                    [
                        (left + (width - side) / 2 - 0.4, top - 9), (left + width - 3, top - 7),
                        (left + width + 1, top + 1), (left + width - side, top + 1),
                    ])
                context.americasLine(ink.ridge, 1.4, [(left - 1, top + 0.8), (left + (width - side) / 2, top - 8.4)])
                context.disc(CGPoint(x: left + (width - side) / 2, y: top - 2.4), 1.5, ink.deep)
            } else {
                context.americasShape(
                    ink.ridge,
                    [
                        (left - 1.4, top + 1), (left + 1.6, top - 4.6), (left + width - 2, top - 4.6),
                        (left + width + 1.4, top + 1),
                    ])
                context.americasBox(ink.pale, left - 1, top + 0.6, width + 2, 1.2)
            }
            for (column, row) in [(0.14, 5.0), (0.42, 5.0), (0.14, 15.0), (0.42, 15.0)] {
                let place = left + width * column
                context.americasBox(ink.pale, place - 0.9, top + row - 0.9, 5, 7.2)
                context.americasBox(ink.deep, place, top + row, 3.2, 5.4)
            }
            for offset in [2.0, 4.4] {
                context.americasBox(
                    color.mix(with: ink.ridge, by: 0.56), left + width - side + offset, top + 2.4, 0.8, frame.height)
            }
        }

        static let harbor: NativeCountryDrawing = { context, ink in
            track(&context, ink)
            station(&context, ink, frame: CGRect(x: 146, y: 31, width: 36, height: 16))
            station(&context, ink, frame: CGRect(x: 84, y: 107, width: 30, height: 18))
            context.americasShape(ink.mid, [(20, 132), (30, 119), (84, 119), (84, 132)])
            context.americasRipples(ink.pale, [(36, 122, 12), (58, 127, 16)])
            for (left, base, color) in [(35.0, 125.0, ink.accent), (60.0, 123.0, ink.roof)] {
                let boat = context.americasPlaced(CGPoint(x: left, y: base))
                boat.americasShape(color, [(-1, -5), (15, -5), (21, -7), (17, 1), (2, 1)])
                boat.americasShape(ink.pale, [(-0.6, -3.4), (19, -3.8), (18.4, -2.4), (0, -2.2)])
                boat.americasBox(ink.pale, 3, -11, 6, 6)
                boat.americasBox(ink.deep, 4.2, -9.6, 3.6, 2.2)
                boat.americasBox(color, 2, -12, 8, 1.4)
                boat.americasLine(ink.ridge, 0.9, [(12, -5), (12, -16)])
            }
            context.americasLand(ink.stone, [(76, 132), (84, 125.6), (96, 123), (222, 122)])
            context.americasBox(ink.ridge, 92, 126.6, 130, 1)
            for left in stride(from: 100.0, to: 222, by: 13) { context.americasBox(ink.slope, left, 123.6, 1, 3) }
            context.ground(ink)
        }

        private static func track(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            context.americasShape(ink.haze, [(92, 122), (146, 40), (184, 40), (141, 122)])
            context.americasShape(ink.stone, [(113, 122), (162, 40), (166, 40), (119, 122)])
            for start in [97.0, 124.0] {
                for part in stride(from: 0.04, to: 0.98, by: 0.075) {
                    let place = CGPoint(x: start + part * 52, y: 118 - part * 74)
                    context.americasBox(ink.americasWood, place.x - 5.4, place.y, 10.8, 1.5)
                }
                for offset in [-3.4, 3.4] {
                    context.americasLine(ink.ridge, 1.1, [(start + offset, 119), (start + offset + 52, 45)])
                }
            }
        }

        private static func station(_ context: inout GraphicsContext, _ ink: NativeCountryInk, frame: CGRect) {
            let left = frame.minX, top = frame.minY, width = frame.width
            context.americasBox(ink.pale, left, top, width, frame.height)
            context.americasBox(ink.stone, left + width * 0.74, top, width * 0.26, frame.height)
            context.americasShape(
                ink.roof,
                [(left - 3, top + 1), (left + 4, top - 7), (left + width - 4, top - 7), (left + width + 3, top + 1)])
            context.americasShape(
                ink.americasSandShade,
                [
                    (left + width * 0.74, top + 1), (left + width * 0.72, top - 7), (left + width - 4, top - 7),
                    (left + width + 3, top + 1),
                ])
            context.americasBox(ink.americasWood, left, top + 1, width, 1.6)
            context.arches(
                CGRect(x: left + 3, y: top + 4, width: width * 0.66, height: frame.height - 4), count: 2, ink.deep)
            context.americasBox(ink.ridge, left + width * 0.8, top + 5, 4, 5)
        }

        static let funicular: NativeCountryTravel = { context, ink, travel in
            for (start, part, color) in [
                (124.0, 0.66 - 0.6 * travel, ink.leaf), (97.0, 0.24 + 0.6 * travel, ink.accent),
            ] {
                let sway = sin(travel * 40) * 0.25
                let car = context.americasPlaced(CGPoint(x: start + part * 52, y: 118 - part * 74 + sway), scale: 0.92)
                car.americasShape(ink.deep, [(-9, -1), (9, -1), (9, 1.4), (-4, 12), (-8, 12)])
                car.americasShape(ink.stone, [(-6, 1.4), (4, 1.4), (-4.6, 8.4)])
                for (left, top) in [(-6.0, 11.4), (7.0, 0.8)] { car.disc(CGPoint(x: left, y: top), 1.9, ink.ridge) }
                car.americasBox(color, -9.6, -15, 19.2, 15)
                car.americasBox(color.mix(with: ink.ridge, by: 0.4), 5, -15, 4.6, 15)
                car.americasShape(ink.pale, [(-11, -14.6), (-9, -17.4), (9, -17.4), (11, -14.6)])
                for left in [-8.0, -3.6, 0.8] { car.americasBox(ink.deep, left, -12.6, 3.4, 6) }
                car.americasBox(ink.deep, 6, -12.6, 2.4, 6)
                car.americasBox(ink.pale, -9.6, -5, 19.2, 1.2)
                for left in [-6.4, -3.0, 0.4] {
                    car.americasBox(color.mix(with: ink.ridge, by: 0.4), left, -3.8, 0.8, 3.8)
                }
            }
        }
    }
#endif
