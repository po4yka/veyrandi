#if os(iOS)
    import SwiftUI

    enum NativeZambiaScene {
        static let falls: NativeCountryDrawing = { context, ink in
            for puffs in [
                [(116.0, 48.0, 6.0), (119.0, 40.0, 6.6), (125.0, 33.0, 7.0), (134.0, 28.0, 5.6)],
                [
                    (157.0, 48.0, 8.0), (160.0, 38.0, 9.0), (168.0, 29.0, 10.0), (180.0, 21.0, 10.0),
                    (194.0, 18.0, 8.0), (205.0, 19.0, 5.4),
                ],
            ] {
                context.easternAfricaPlume(puffs, ink.haze)
            }
            context.easternAfricaCrown([(92, 47, 5.4), (100, 44, 6.4), (108, 47, 5)], ink)
            context.easternAfricaCrown([(134, 47, 5), (142, 45, 5.6), (149, 48, 4)], ink)
            context.easternAfricaCrown([(190, 46, 5), (199, 42, 7), (209, 44, 6), (218, 42, 6)], ink)
            context.fill(
                .polygon([(62, 132), (70, 96), (78, 74), (82, 56), (88, 49), (220, 47), (220, 132)]),
                with: .color(ink.ridge))
            context.fill(
                .polygon([(70, 96), (78, 74), (82, 56), (88, 49), (86, 66), (88, 84), (78, 104), (74, 124)]),
                with: .color(ink.mid))
            context.fill(.polygon([(86, 52), (88, 48), (220, 46), (220, 52)]), with: .color(ink.mid))
            curtain(context, ink)
        }

        private static func curtain(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            for (left, width) in [
                (90.0, 13.0), (107.0, 24.0), (136.0, 9.0), (149.0, 32.0), (185.0, 12.0), (201.0, 24.0),
            ] {
                context.fill(
                    .polygon([(left, 50), (left + width, 50), (left + width + 1.4, 126), (left - 1.4, 126)]),
                    with: .color(ink.pale))
                context.fill(.box(left, 48.6, width, 2), with: .color(ink.haze))
                for streak in 0..<Int(width / 4.4) {
                    let place = left + 2.4 + Double(streak) * 4.4, drop = Double((streak * 5 + Int(left)) % 4) * 7
                    context.fill(.box(place, 54 + drop, 1.3, 34 + drop), with: .color(ink.stone))
                }
            }
            for (tone, lift) in [(ink.stone, 0.0), (ink.haze, 3.0)] {
                context.easternAfricaPlume(
                    [
                        (84, 124, 9), (97, 117, 9), (109, 121, 9), (122, 113, 11), (137, 118, 9), (151, 112, 11),
                        (166, 118, 9), (180, 113, 10), (195, 119, 9),
                    ].map { ($0.0, $0.1 + lift, $0.2) }, tone)
                context.fill(.box(80, 117 + lift, 120, 14 - lift), with: .color(tone))
            }
        }

        static let bridge: NativeCountryDrawing = { context, ink in
            context.fill(
                .polygon([(24, 132), (34, 110), (41, 93), (62, 93), (66, 106), (74, 116), (78, 132)]),
                with: .color(ink.mid))
            context.fill(
                .polygon([(54, 93), (62, 93), (66, 106), (74, 116), (78, 132), (58, 132), (62, 114)]),
                with: .color(ink.ridge))
            context.fill(
                .polygon([(192, 132), (196, 114), (204, 104), (207, 93), (220, 93), (220, 132)]), with: .color(ink.mid))
            context.fill(
                .polygon([(192, 132), (196, 114), (204, 104), (206, 112), (204, 132)]), with: .color(ink.ridge))
            for (left, top, width) in [
                (36.0, 112.0, 12.0), (42.0, 102.0, 10.0), (209.0, 104.0, 9.0), (208.0, 116.0, 12.0),
            ] {
                context.fill(.box(left, top, width, 1.2), with: .color(ink.slope))
            }
            truss(context, ink)
            context.fill(.box(38, 89.6, 182, 3.2), with: .color(ink.deep))
            for post in 0..<30 { context.fill(.box(39 + Double(post) * 6.2, 86, 0.8, 4), with: .color(ink.deep)) }
            context.fill(.box(38, 85.6, 182, 0.9), with: .color(ink.deep))
        }

        private static func truss(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            func chord(_ part: Int, _ top: Double, _ drop: Double) -> (Double, Double) {
                let place = Double(part) / 9 - 1
                return (134 + place * 66, top + place * place * drop)
            }
            let upper = (0...18).map { chord($0, 94.4, 17) }, lower = (0...18).map { chord($0, 99.4, 21) }
            context.easternAfricaLine(upper, 1.6, ink.deep)
            context.easternAfricaLine(lower, 2, ink.deep)
            for index in 0...18 {
                context.easternAfricaLine([upper[index], lower[index]], 0.9, ink.deep)
                if index > 0 {
                    let rising = index.isMultiple(of: 2)
                    context.easternAfricaLine(
                        [rising ? upper[index - 1] : lower[index - 1], rising ? lower[index] : upper[index]], 0.8,
                        ink.deep)
                }
                if index.isMultiple(of: 2) {
                    context.easternAfricaLine([(upper[index].0, 91), upper[index]], 1.2, ink.deep)
                }
            }
            for left in [65.0, 197.0] { context.fill(.box(left, 118, 6, 4), with: .color(ink.stone)) }
        }

        static let rapids: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([(64, 140), (76, 126), (110, 124), (160, 125), (196, 124), (206, 140), (130, 144)]),
                with: .color(ink.mid))
            for (left, top) in [(88.0, 126.4), (112.0, 128.0), (134.0, 126.0), (154.0, 128.0), (174.0, 126.4)] {
                context.fill(.box(left, top, 15, 1), with: .color(ink.pale))
            }
            for (left, width) in [(103.0, 9.0), (147.0, 11.0), (170.0, 8.0)] {
                context.fill(
                    .easternAfricaDome(left, base: 129, width: width, height: width * 0.4), with: .color(ink.deep))
            }
            context.easternAfricaCrown([(44, 125, 5), (52, 122, 7), (61, 126, 5)], ink)
            context.easternAfricaCrown([(202, 125, 6), (211, 119, 8), (220, 122, 7)], ink)
            context.ground(ink)
        }

        static func steamTrain(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let train = context.easternAfricaPlaced(40 + 76 * travel, 89.6), pulse = sin(travel * 30)
            train.easternAfricaPlume(
                [
                    (67.6, -18.6, 1.4), (64.6, -21.4, 2.2), (59.6, -23.8 + pulse * 0.4, 3),
                    (53, -25 - pulse * 0.4, 3.6), (45.6, -26.4 + pulse * 0.5, 3),
                    (39, -26.6, 2),
                ], ink.stone)
            for car in 0..<2 {
                let left = Double(car) * 21
                train.fill(.box(left, -12, 19.4, 9.6), with: .color(ink.accent))
                train.fill(.box(left, -5, 19.4, 1), with: .color(ink.roof))
                train.fill(
                    .polygon([(left - 0.6, -11.6), (left + 1, -14), (left + 18.4, -14), (left + 20, -11.6)]),
                    with: .color(ink.ridge))
                train.windows(CGRect(x: left + 1, y: -11, width: 17.4, height: 5.6), columns: 4, rows: 1, ink.deep)
                for wheel in [3.4, 6.8, 12.8, 16.2] { train.disc(CGPoint(x: left + wheel, y: -1.7), 1.6, ink.deep) }
                train.fill(.box(left + 19, -4, 2.6, 1), with: .color(ink.deep))
            }
            engine(train, ink, travel * 76 / 2.3)
        }

        private static func engine(_ context: GraphicsContext, _ ink: NativeCountryInk, _ turn: Double) {
            context.fill(.polygon([(41.6, -11), (48.6, -11), (48.6, -3), (42.4, -3)]), with: .color(ink.deep))
            context.fill(.polygon([(42, -11), (44, -12.6), (47, -12.2), (48.4, -11)]), with: .color(ink.ridge))
            context.fill(.box(49.6, -14.6, 7.4, 12), with: .color(ink.roof))
            context.fill(.box(48.8, -15.6, 9, 1.6), with: .color(ink.deep))
            context.fill(.box(51, -12.6, 4, 3.6), with: .color(ink.pale))
            context.fill(.box(56, -10.6, 15, 7), with: .color(ink.deep))
            for band in [60.0, 65.0] { context.fill(.box(band, -10.6, 0.9, 6), with: .color(ink.accent)) }
            context.fill(.polygon([(66.4, -10), (66, -16), (69.4, -16), (69, -10)]), with: .color(ink.deep))
            context.fill(.box(65.2, -16.8, 5, 1.5), with: .color(ink.deep))
            context.fill(.easternAfricaDome(62, base: -10.4, width: 4, height: 3), with: .color(ink.accent))
            context.disc(CGPoint(x: 71.4, y: -9.4), 1.1, ink.pale)
            context.fill(.polygon([(70, -4), (75, -0.4), (70, -0.4)]), with: .color(ink.roof))
            for wheel in [44.0, 47.4, 69.6] { context.disc(CGPoint(x: wheel, y: -1.5), 1.4, ink.deep) }
            for wheel in [52.4, 58.0, 63.6] {
                context.disc(CGPoint(x: wheel, y: -2.4), 2.4, ink.roof)
                context.disc(CGPoint(x: wheel, y: -2.4), 0.8, ink.pale)
            }
            let crank = (cos(turn) * 1.3, sin(turn) * 1.3 - 2.4)
            context.easternAfricaLine([(52.4 + crank.0, crank.1), (63.6 + crank.0, crank.1)], 0.9, ink.pale)
            context.easternAfricaLine([(63.6 + crank.0, crank.1), (69, -4)], 0.8, ink.pale)
        }
    }
#endif
