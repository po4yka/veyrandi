#if os(iOS)
    import SwiftUI

    extension NativeGreenlandScene {
        static let village: NativeCountryDrawing = { context, ink in
            shore(context, ink)
            house(context, ink, CGRect(x: 140, y: 92, width: 20, height: 13), wall: ink.leaf)
            house(context, ink, CGRect(x: 176, y: 85, width: 22, height: 14), wall: ink.accent)
            house(context, ink, CGRect(x: 156, y: 104, width: 23, height: 15), wall: ink.roof)
            house(context, ink, CGRect(x: 194, y: 100, width: 24, height: 16), wall: ink.mid)
            context.ground(ink)
        }

        static func shore(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeShapes([
                (
                    ink.stone,
                    [
                        (116, 132), (122, 122), (130, 118), (134, 110), (142, 108), (150, 106), (164, 104), (176, 101),
                        (188, 99), (202, 100), (212, 97), (220, 97), (220, 132),
                    ]
                ),
                (ink.slope, [(130, 118), (134, 110), (142, 108), (140, 120), (146, 132), (128, 132)]),
                (ink.slope, [(150, 106), (164, 104), (156, 118), (160, 132), (148, 132), (146, 118)]),
                (ink.slope, [(180, 116), (194, 114), (190, 122), (196, 132), (176, 132)]),
                (ink.slope, [(212, 97), (220, 97), (220, 132), (208, 132), (214, 118)]),
                (ink.mid, [(116, 132), (122, 125), (150, 123), (170, 126), (192, 122), (220, 125), (220, 132)]),
            ])
        }

        static func house(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect, wall: Color) {
            let front = frame.minX + frame.width * 0.46, peak = frame.minX + frame.width * 0.23, ridge = frame.minY - 10
            context.westernEuropeBars(ink.haze, [[frame.minX, frame.maxY - 1, frame.width, 4.4]])
            context.westernEuropeBars(ink.mid, [[front, frame.maxY - 1, frame.maxX - front, 4.4]])
            context.westernEuropeBars(ink.westernEuropeBrick, [[frame.maxX - 8, ridge - 3, 3, 6]])
            context.westernEuropeShapes([
                (
                    wall.mix(with: ink.deep, by: 0.28),
                    [(front, frame.minY), (frame.maxX, frame.minY), (frame.maxX, frame.maxY), (front, frame.maxY)]
                ),
                (
                    wall,
                    [
                        (frame.minX, frame.minY), (peak, ridge + 1), (front, frame.minY), (front, frame.maxY),
                        (frame.minX, frame.maxY),
                    ]
                ),
                (
                    ink.deep,
                    [
                        (peak, ridge - 1), (frame.maxX - 1, ridge - 1), (frame.maxX + 2, frame.minY + 1),
                        (front + 1.4, frame.minY + 1),
                    ]
                ),
                (
                    ink.pale,
                    [
                        (frame.minX - 1.6, frame.minY + 1), (peak, ridge - 1), (front + 1.4, frame.minY + 1),
                        (front - 0.2, frame.minY + 1), (peak, ridge + 1.6), (frame.minX + 0.2, frame.minY + 1),
                    ]
                ),
            ])
            context.westernEuropeBars(
                ink.pale, [[frame.minX, frame.minY, 0.9, frame.height], [front - 0.5, frame.minY, 1, frame.height]])
            for left in [frame.minX + 2.2, frame.minX + 5.8, front + 2.6, front + 7.4] {
                context.westernEuropeBars(ink.pale, [[left - 0.6, frame.minY + 2.6, 3.4, 5.4]])
                context.westernEuropeBars(ink.deep, [[left + 0.1, frame.minY + 3.3, 2, 4]])
            }
        }

        static func whale(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var sea = context
            sea.clip(to: .box(0, 0, 220, 118))
            roll(sea, ink, travel)
            fluke(sea, ink, travel)
        }

        static func roll(_ sea: GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            guard travel < 0.44 else { return }
            let part = travel / 0.44, rise = sin(.pi * (0.2 + 0.8 * part)) * 13
            var back = sea
            back.translateBy(x: 46 + 30 * travel, y: 120 - rise)
            back.rotate(by: .degrees(-5 + 22 * part))
            back.westernEuropeCurve(
                ink.deep,
                [(-26, 9), (-16, 3), (-8, 0.6), (-4, -2.6), (-1, 0), (10, 0.4), (20, 2), (27, 6), (24, 14), (-20, 16)])
            back.westernEuropeCurve(ink.ridge, [(4, 1.4), (14, 1.8), (24, 5), (16, 5), (6, 4)])
            sea.westernEuropeBars(ink.pale, [[24 + 30 * travel, 117, 44, 1]])
            guard part < 0.64 else { return }
            let puff = sin(.pi * part / 0.64), top = 112 - rise
            sea.westernEuropeDiscs(
                ink.haze,
                [
                    (0.0, 4.0, 1.4), (-1.0, 9.0, 2.4), (3.0, 11.0, 2.4), (-3.0, 15.0, 3.2), (2.0, 17.0, 3.6),
                    (6.0, 15.0, 2.6),
                ]
                .map { [62 + 30 * travel + $0.0, top - $0.1 * puff, $0.2 * puff] })
        }

        static func fluke(_ sea: GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            guard travel > 0.34 else { return }
            let part = min(1, (travel - 0.34) / 0.26), ease = part * part * (3 - 2 * part)
            let sway = sin(travel * 9) * 1.4
            var tail = sea
            tail.translateBy(x: 68 + 6 * travel, y: 120 - 24 * ease)
            tail.rotate(by: .degrees(sway))
            tail.westernEuropeCurve(ink.deep, [(-3, 4), (3, 4), (4, 14), (6.4, 30), (-6.4, 30), (-4, 14)])
            for side in [-1.0, 1.0] {
                tail.westernEuropeCurve(
                    ink.deep,
                    [
                        (0, 1.6), (side * 7, -2.4), (side * 14, -6), (side * 20, -8.4), (side * 22, -7.4),
                        (side * 17, 0),
                        (side * 10, 5), (side * 3, 8.4), (0, 8),
                    ])
                tail.westernEuropeCurve(
                    ink.pale,
                    [
                        (side * 5, 1.4), (side * 12, -2.4), (side * 18, -5.8), (side * 15, -0.6), (side * 9, 3),
                        (side * 5, 4.4),
                    ])
            }
            let drop = 1 - ease * 0.4
            for (left, fall) in [(-15.0, 7.0), (-10.0, 12.0), (-6.0, 9.0), (7.0, 10.0), (11.0, 13.0), (16.0, 6.0)] {
                tail.westernEuropeBars(ink.haze, [[left, 3 - abs(left) * 0.2, 1, fall * drop]])
            }
            sea.westernEuropeBars(ink.pale, [[58 + 6 * travel, 117, 20, 1]])
        }
    }
#endif
